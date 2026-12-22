import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../scanner/scan.dart';

const bridge = MethodChannel('my.simpan/wallet');
const lists = ['Daily', 'Work', 'Personal'];
final _random = Random.secure();
Uint8List randomBytes(int length) =>
    Uint8List.fromList(List.generate(length, (_) => _random.nextInt(256)));

enum Section {
  mine('My QR codes'),
  others('Others');

  const Section(this.title);
  final String title;
}

class CardData {
  final Section section;
  final String id, label, category, bank, displayName;
  final SymbolData code;
  final int color, created;
  final bool favorite;
  final List<int> playlists;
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
    this.playlists = const [],
  }) : id = id ?? base64UrlEncode(randomBytes(12)),
       created = created ?? DateTime.now().millisecondsSinceEpoch;
  CardData update({
    String? name,
    String? group,
    String? bank,
    String? displayName,
    int? shade,
    bool? star,
    Section? section,
    List<int>? lists,
  }) => CardData(
    code,
    name ?? label,
    group ?? category,
    shade ?? color,
    id: id,
    created: created,
    favorite: star ?? favorite,
    bank: bank ?? this.bank,
    displayName: displayName ?? this.displayName,
    section: section ?? this.section,
    playlists:
        lists ?? (section != null && section != this.section ? [] : playlists),
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': label,
    'bank': bank,
    'displayName': displayName,
    'group': category,
    'shade': color,
    'star': favorite,
    'section': section.name,
    'created': created,
    'lists': playlists,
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
      section: Section.values.byName(m['section'] ?? 'mine'),
      playlists: restoring ? [] : List<int>.from(m['lists']),
    );
    if (card.label.trim().isEmpty ||
        card.label.length > 80 ||
        card.bank.length > 40 ||
        card.displayName.length > 240 ||
        card.category.length > 48 ||
        card.color < 0 ||
        card.color >= 6 ||
        !RegExp(r'^[a-zA-Z0-9_-]{16}$').hasMatch(card.id) ||
        card.playlists.any((n) => n < 0 || n >= lists.length))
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

const limit = 20 * 1024 * 1024;
final _algorithm = AesGcm.with256bits();
Future<Uint8List> seal(
  List<CardData> cards,
  SecretKey key, {
  List<int> salt = const [],
}) async {
  final body = utf8.encode(jsonEncode(cards));
  if (body.length > limit - 64 || cards.length > 250)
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
  if (raw.length > 250) throw const FormatException();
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
  return seal(
    args.$1.map((e) => e.update(lists: [])).toList(),
    await derive(args.$2, salt),
    salt: salt,
  );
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
    if (!await f.exists()) return [];
    return openVault(await f.readAsBytes(), await key(f));
  }

  static Future<void> publish(List<CardData> cards) =>
      bridge.invokeMethod<void>('widgets', [
        for (final card in cards)
          if (card.playlists.isNotEmpty)
            {'lists': card.playlists, 'png': card.code.png},
      ]);
  static Future<void> save(List<CardData> before, List<CardData> cards) async {
    final f = await file();
    final bytes = await seal(cards, await key(f));
    final pending = File('${f.path}.new');
    await pending.writeAsBytes(bytes, flush: true);
    if (before.any((c) => c.playlists.isNotEmpty)) await publish([]);
    await pending.rename(f.path);
  }
}
