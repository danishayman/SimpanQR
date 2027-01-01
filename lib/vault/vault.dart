import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../scanner/scan.dart';

const bridge = MethodChannel('my.simpan/wallet');
final _random = Random.secure();
Uint8List randomBytes(int length) =>
    Uint8List.fromList(List.generate(length, (_) => _random.nextInt(256)));

/// Where a card is kept: My QR, Others or a category the user made. Only My QR
/// always stays.
class Section {
  const Section(this.id, this.title);

  /// A new category. Its id stays the same when it is renamed.
  Section.named(String title)
    : this(base64UrlEncode(randomBytes(12)), fit(title.trim(), 96));
  static const mine = Section('mine', 'My QR');
  static const others = Section('others', 'Others');
  static const fixed = [mine, others];

  final String id, title;
  bool get custom => this != mine;

  /// Others, unless the user gave it another meaning.
  bool get people => this == others && title == others.title;

  static Section read(Object? id, Object? title) {
    if (id == null || id == mine.id) return mine;
    // Versions before 1.6.1 stored no name for Others.
    if (id == others.id && title == null) return others;
    if (id is! String ||
        id != others.id && !RegExp(r'^[a-zA-Z0-9_-]{16}$').hasMatch(id) ||
        title is! String ||
        title.trim().isEmpty ||
        title.length > 96)
      throw const FormatException();
    return Section(id, title);
  }

  @override
  bool operator ==(Object other) => other is Section && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

/// Cuts text to what a stored card may hold. Text fields count an emoji as one
/// character, but it can take many units here, and one card over the limit
/// would stop the whole wallet from opening.
String fit(String text, int units) {
  final out = StringBuffer();
  for (final part in text.characters) {
    if (out.length + part.length > units) break;
    out.write(part);
  }
  return '$out';
}

class CardData {
  final Section section;
  final String id, label, bank, displayName;

  /// No longer shown. Kept so existing cards and older backups stay intact.
  final String category;
  final SymbolData code;
  final int color, created;
  final bool favorite;
  CardData(
    this.code,
    this.label,
    this.category,
    this.color, {
    String? id,
    int? created,
    this.favorite = false,
    this.bank = '',
    this.displayName = '',
    this.section = Section.mine,
  }) : id = id ?? base64UrlEncode(randomBytes(12)),
       created = created ?? DateTime.now().millisecondsSinceEpoch;
  CardData update({
    SymbolData? code,
    String? name,
    String? bank,
    String? displayName,
    int? shade,
    bool? star,
    Section? section,
  }) => CardData(
    code ?? this.code,
    name ?? label,
    category,
    shade ?? color,
    id: id,
    created: created,
    favorite: star ?? favorite,
    bank: bank ?? this.bank,
    displayName: displayName ?? this.displayName,
    section: section ?? this.section,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': label,
    'bank': bank,
    'displayName': displayName,
    'group': category,
    'shade': color,
    'star': favorite,
    'section': section.id,
    if (section.custom) 'sectionTitle': section.title,
    'created': created,
    'png': base64Encode(code.png),
    'words': code.words,
    'text': code.text,
  };
  static CardData read(Map<String, dynamic> m, bool restoring) {
    final card = CardData(
      SymbolData(base64Decode(m['png']), m['words'], m['text']),
      m['name'],
      m['group'],
      m['shade'],
      id: m['id'],
      created: m['created'],
      favorite: m['star'],
      bank: m['bank'] ?? '',
      displayName: m['displayName'] ?? '',
      section: Section.read(m['section'], m['sectionTitle']),
    );
    if (card.label.trim().isEmpty ||
        card.label.length > 80 ||
        card.bank.length > 40 ||
        card.displayName.length > 240 ||
        card.category.length > 48 ||
        card.color < 0 ||
        card.color >= 6 ||
        !RegExp(r'^[a-zA-Z0-9_-]{16}$').hasMatch(card.id))
      throw const FormatException();
    if (restoring) {
      final found = scan(card.code.png).single;
      if (found.words != card.code.words || found.text != card.code.text)
        throw const FormatException();
      return CardData(
        found,
        card.label,
        card.category,
        card.color,
        id: card.id,
        created: card.created,
        favorite: card.favorite,
        bank: card.bank,
        displayName: card.displayName,
        section: card.section,
      );
    }
    return card;
  }
}

List<CardData> _mend(List<CardData> cards) => [
  for (final c in cards) c.update(code: mended(c.code)),
];

const limit = 20 * 1024 * 1024;

/// The most cards one wallet or backup holds.
const maxCodes = 250;
final _algorithm = AesGcm.with256bits();
Future<Uint8List> seal(
  List<CardData> cards,
  SecretKey key, {
  List<int> salt = const [],
}) async {
  final body = utf8.encode(jsonEncode(cards));
  if (body.length > limit - 64 || cards.length > maxCodes)
    throw const FormatException();
  final header = [...ascii.encode(salt.isEmpty ? 'SQV1' : 'SQB1'), ...salt];
  final box = await _algorithm.encrypt(body, secretKey: key, aad: header);
  return Uint8List.fromList([...header, ...box.concatenation()]);
}

Future<List<CardData>> openVault(
  Uint8List data,
  SecretKey key, {
  bool restoring = false,
}) async {
  final offset = restoring ? 20 : 4;
  if (data.length > limit ||
      data.length < offset + 28 ||
      ascii.decode(data.take(4).toList()) != (restoring ? 'SQB1' : 'SQV1'))
    throw const FormatException();
  final box = SecretBox.fromConcatenation(
    data.sublist(offset),
    nonceLength: 12,
    macLength: 16,
  );
  final plain = await _algorithm.decrypt(
    box,
    secretKey: key,
    aad: data.sublist(0, offset),
  );
  final raw = jsonDecode(utf8.decode(plain)) as List;
  if (raw.length > maxCodes) throw const FormatException();
  final result = raw.map((m) => CardData.read(m, restoring)).toList();
  if (result.map((c) => c.id).toSet().length != result.length)
    throw const FormatException();
  return result;
}

Future<SecretKey> derive(String password, List<int> salt) => Pbkdf2(
  macAlgorithm: Hmac.sha256(),
  iterations: 600000,
  bits: 256,
).deriveKeyFromPassword(password: password, nonce: salt);
Future<Uint8List> backup((List<CardData>, String) args) async {
  final salt = randomBytes(16);
  return seal(args.$1, await derive(args.$2, salt), salt: salt);
}

Future<List<CardData>> restore((Uint8List, String) args) async {
  final bytes = args.$1;
  if (bytes.length < 48 || bytes.length > limit) throw const FormatException();
  return openVault(
    bytes,
    await derive(args.$2, bytes.sublist(4, 20)),
    restoring: true,
  );
}

/// The picture a card came from, sealed for that card alone.
Future<Uint8List> _sealPhoto((List<int>, String, Uint8List) args) async {
  final box = await _algorithm.encrypt(
    args.$3,
    secretKey: SecretKey(args.$1),
    aad: ascii.encode('SQP1${args.$2}'),
  );
  return box.concatenation();
}

Future<Uint8List> _openPhoto((List<int>, String, Uint8List) args) async =>
    Uint8List.fromList(
      await _algorithm.decrypt(
        SecretBox.fromConcatenation(args.$3, nonceLength: 12, macLength: 16),
        secretKey: SecretKey(args.$1),
        aad: ascii.encode('SQP1${args.$2}'),
      ),
    );

class Vault {
  static const storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static Future<bool> locked() async =>
      (await storage.read(key: 'lock')) == 'yes';
  static Future<void> setLock(bool on) =>
      storage.write(key: 'lock', value: on ? 'yes' : 'no');

  /// Null until the welcome page is answered. Empty when it was skipped.
  static Future<String?> name() async =>
      (await storage.read(key: 'welcomed')) == 'yes'
          ? await storage.read(key: 'name') ?? ''
          : null;
  static Future<void> setName(String name) async {
    // Writing null removes the entry.
    await storage.write(key: 'name', value: name.isEmpty ? null : name);
    await storage.write(key: 'welcomed', value: 'yes');
  }

  static Future<File> file() async =>
      File('${(await bridge.invokeMethod<String>("directory"))!}/wallet.sq');
  static Future<SecretKey> key(File f) async {
    var encoded = await storage.read(key: 'wallet-key');
    if (encoded == null) {
      if (await f.exists()) throw StateError('Missing device key');
      encoded = base64Encode(randomBytes(32));
      await storage.write(key: 'wallet-key', value: encoded);
    }
    return SecretKey(base64Decode(encoded));
  }

  static Future<List<CardData>> load() async {
    final f = await file();
    if (!await f.exists()) {
      await storage.write(key: 'mended', value: 'yes');
      return [];
    }
    var cards = await openVault(await f.readAsBytes(), await key(f));
    // Versions before 1.7.2 kept codes with a logo as they were read. Once is
    // enough, because new and restored codes are mended as they are scanned.
    if (await storage.read(key: 'mended') != 'yes') {
      try {
        cards = await compute(_mend, cards);
        await save(cards);
        await storage.write(key: 'mended', value: 'yes');
      } catch (_) {
        /* The cards still work. Tried again at the next start. */
      }
    }
    return named(cards);
  }

  /// My QR, Others and the user's categories in the user's order, including
  /// ones that only came with restored cards.
  static Future<List<Section>> sections(List<CardData> cards) async {
    final stored = await storage.read(key: 'sections');
    final data = stored == null ? null : jsonDecode(stored);
    final kept = [
      for (final m in (data is Map ? data['all'] : data ?? const []) as List)
        Section.read(m['id'], m['title']),
    ];
    return {
      // Versions before 1.6.3 always showed My QR first and did not store it.
      if (!kept.contains(Section.mine)) Section.mine,
      // A plain list is from 1.6.0, where Others could not be changed. A name
      // that came with a restored card is kept.
      if (data is! Map)
        cards
                .map((c) => c.section)
                .where((s) => s == Section.others)
                .firstOrNull ??
            Section.others,
      ...kept,
      for (final c in cards) c.section,
    }.toList();
  }

  static Future<void> setSections(List<Section> all) => storage.write(
    key: 'sections',
    value: jsonEncode({
      'all': [
        for (final s in all) {'id': s.id, 'title': s.title},
      ],
    }),
  );

  /// Gives cards the current names of their categories.
  static Future<List<CardData>> named(List<CardData> cards) async {
    final all = await sections(cards);
    return [
      for (final c in cards)
        c.update(section: all.firstWhere((s) => s == c.section)),
    ];
  }

  static Future<void> save(List<CardData> cards) async {
    final f = await file();
    final bytes = await seal(cards, await key(f));
    final pending = File('${f.path}.new');
    await pending.writeAsBytes(bytes, flush: true);
    await pending.rename(f.path);
    _tidy(f.parent, {for (final c in cards) c.id});
  }

  /// Photos must not outlive their card. A failure here is retried next save.
  static void _tidy(Directory folder, Set<String> ids) {
    try {
      for (final item in folder.listSync()) {
        final id = RegExp(
          r'photo-([a-zA-Z0-9_-]{16})(\.new)?$',
        ).firstMatch(item.path)?.group(1);
        if (id != null && !ids.contains(id)) item.deleteSync();
      }
    } on FileSystemException {
      /* The card itself is already saved. */
    }
  }

  static File _photo(File wallet, String id) =>
      File('${wallet.parent.path}/photo-$id');

  /// Keeps the picture a card came from, next to the wallet.
  static Future<void> savePhoto(String id, Uint8List bytes) async {
    final wallet = await file();
    final secret = await (await key(wallet)).extractBytes();
    final sealed = await compute(_sealPhoto, (secret, id, bytes));
    final target = _photo(wallet, id);
    final pending = File('${target.path}.new');
    await pending.writeAsBytes(sealed, flush: true);
    await pending.rename(target.path);
  }

  /// Null for cards added before pictures were kept, or restored elsewhere.
  static Future<Uint8List?> photo(String id) async {
    final wallet = await file();
    final source = _photo(wallet, id);
    if (!await source.exists()) return null;
    final secret = await (await key(wallet)).extractBytes();
    return compute(_openPhoto, (secret, id, await source.readAsBytes()));
  }
}
