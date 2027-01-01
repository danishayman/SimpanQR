import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:share_plus/share_plus.dart';
import 'scanner/scan.dart';
import 'vault/vault.dart';
import 'wallet/about.dart';
import 'wallet/banks.dart';
import 'wallet/card_list.dart';
import 'wallet/cards_page.dart';
import 'wallet/choose.dart';
import 'wallet/design.dart';
import 'wallet/marks.dart';
import 'wallet/premium.dart';
import 'wallet/sections.dart';
import 'wallet/stack.dart';
import 'wallet/theme.dart';
import 'wallet/welcome.dart';
import 'wallet/widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode) {
    FlutterError.onError = (_) {};
    PlatformDispatcher.instance.onError = (_, __) => true;
  }
  // Android opens this route when a widget is dropped on the home screen.
  final choosing = PlatformDispatcher.instance.defaultRouteName == '/widget';
  runApp(choosing ? const ChooseApp() : const Wallet());
}

class Wallet extends StatefulWidget {
  const Wallet({super.key});
  @override
  State<Wallet> createState() => _WalletState();
}

class _WalletState extends State<Wallet> with WidgetsBindingObserver {
  final navigator = GlobalKey<NavigatorState>();
  final messenger = GlobalKey<ScaffoldMessengerState>();
  final auth = LocalAuthentication();
  List<CardData> cards = [];
  String sort = 'Custom';

  /// The user's display name. Null until the welcome page is answered.
  String? owner;
  bool stars = false,
      locked = true,
      protected = true,
      busy = false,
      authenticating = false,
      hidden = false,
      ready = false,
      premium = false,
      offering = false;
  ThemeMode mode = ThemeMode.system;

  /// Whether home shows rows instead of the stack, now and when it opens.
  bool listed = false, startListed = false;
  String? active;
  Section section = Section.mine;
  List<Section> sections = Section.fixed;
  List<CardData> get inSection =>
      cards.where((c) => c.section == section).toList();
  void switchSection(Section next, {String? focus}) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      section = next;
      active = focus;
      stars = false;
      sort = 'Custom';
    });
  }

  Completer<void>? gate;
  BuildContext get page => navigator.currentState!.overlay!.context;
  void notify(String text, {int seconds = 8}) {
    messenger.currentState
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(text), duration: Duration(seconds: seconds)),
      );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unlock(initial: true).then((_) {
        started = true;
        follow();
      });
    });
  }

  /// The card tapped in a widget, until its code is on screen.
  String? tapped;
  Route<void>? shown;
  bool started = false;

  /// Set while images shared from other apps may be left to read.
  bool waiting = false;

  /// Shows the code that was tapped in a widget, or adds an image shared from
  /// another app, after unlocking if needed.
  Future<void> follow() async {
    if (!started || authenticating || !hasWidgets) return;
    final String? id;
    final bool fresh;
    try {
      id = await bridge.invokeMethod<String>('opened');
      fresh = await bridge.invokeMethod<bool>('arrived') ?? false;
    } catch (_) {
      return;
    }
    // Asks to unlock once. If that is cancelled, the image waits for the next
    // unlock.
    if (id == null && !fresh) return;
    tapped = id;
    if (fresh) waiting = true;
    final occupied = busy;
    if (locked) {
      await unlock();
    } else {
      reveal();
      unawaited(receive());
    }
    if (fresh && occupied && busy && !locked) {
      notify('Finish this first. The shared QR opens next.', seconds: 4);
    }
  }

  /// Adds the shared images one by one, once nothing else is going on. Each
  /// [task] that ends calls this again, until none are left.
  Future<void> receive() async {
    if (!waiting || busy || locked || owner == null) return;
    await task(() async {
      final Uint8List? bytes;
      try {
        // The other app may have to download it first, or never answer.
        bytes = await bridge
            .invokeMethod<Uint8List>('shared')
            .timeout(const Duration(seconds: 30));
      } catch (_) {
        notify(unreadable);
        return;
      }
      if (bytes == null) {
        waiting = false;
        return;
      }
      await gate?.future;
      navigator.currentState!.popUntil((route) => route.isFirst);
      // A shared code is usually someone else's.
      await addFrom(
        bytes,
        sections.firstWhere((s) => s == Section.others, orElse: () => section),
      );
    });
  }

  void reveal() {
    final id = tapped;
    tapped = null;
    // The widget pop-up sends this instead of a card.
    if (id == 'premium') {
      offer();
      return;
    }
    final card = cards.where((c) => c.id == id).firstOrNull;
    if (card == null) return;
    switchSection(card.section, focus: card.id);
    present(card);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      hidden = state != AppLifecycleState.resumed;
      final left = away;
      if (!hidden && left != null) {
        away = null;
        if (DateTime.now().difference(left) > patience) lock();
      }
      if (!hidden) {
        returned?.complete();
        returned = null;
      }
      if ((state == AppLifecycleState.paused ||
              state == AppLifecycleState.hidden) &&
          protected &&
          !authenticating) {
        // Picking a file is part of using the app, unless it takes too long.
        if (outside) {
          away ??= DateTime.now();
        } else {
          lock();
        }
      }
    });
    if (!hidden) {
      follow();
      if (!locked) checkPremium();
    }
  }

  /// Google Play may have confirmed or refunded a payment since the last time.
  Future<bool?> checkPremium() async {
    final owned = await Premium.check();
    if (owned != null && mounted) setState(() => premium = owned);
    return owned;
  }

  /// Shows what Premium adds. True once the user owns it.
  Future<bool> offer([String? reason]) async {
    if (offering) return premium;
    offering = true;
    try {
      await Navigator.push<void>(
        page,
        MaterialPageRoute(
          builder:
              (_) => PremiumPage(
                owned: premium,
                reason: reason,
                onRestore: checkPremium,
                onBuy: () async {
                  // Google Play's payment sheet covers the app.
                  final deal = await outdoors(Premium.buy);
                  if (deal == Deal.bought) setState(() => premium = true);
                  return deal;
                },
              ),
        ),
      );
    } finally {
      offering = false;
    }
    return premium;
  }

  int get space => (premium ? maxCodes : freeCodes) - cards.length;

  /// Whether another code fits, after offering Premium if that would help.
  Future<bool> room() async {
    if (cards.length >= maxCodes) {
      notify('The wallet is full. It holds up to $maxCodes codes.');
      return false;
    }
    return space > 0 ||
        await offer('You have used the $freeCodes codes in the free version.');
  }

  /// Set while the system's file screens are open on top of the app.
  bool outside = false;
  DateTime? away;
  static const patience = Duration(minutes: 5);
  Future<T> outdoors<T>(Future<T> Function() run) async {
    outside = true;
    try {
      return await run();
    } finally {
      outside = false;
    }
  }

  void lock() {
    if (!protected) return;
    locked = true;
    gate ??= Completer<void>();
    tapped = null;
  }

  Completer<void>? returned;

  /// The system prompt covers the app, and reports success before the app is
  /// back in front. Wait for that instead of treating it as having left.
  Future<bool> inFront() async {
    if (!hidden) return true;
    try {
      await (returned ??= Completer<void>()).future.timeout(
        const Duration(seconds: 5),
      );
      return true;
    } on TimeoutException {
      return false;
    }
  }

  Future<bool> authenticate() async {
    final before = authenticating;
    authenticating = true;
    try {
      return await auth.authenticate(
        localizedReason: 'Verify your identity for SimpanQR',
        options: const AuthenticationOptions(stickyAuth: true),
      );
    } finally {
      authenticating = before;
    }
  }

  Future<void> unlock({bool initial = false}) async {
    if (authenticating) return;
    setState(() => authenticating = true);
    try {
      protected = await Vault.locked();
      if (initial) {
        final choice = await Vault.storage.read(key: 'theme');
        mode =
            ThemeMode.values.where((m) => m.name == choice).firstOrNull ??
            ThemeMode.system;
        startListed = await Vault.storage.read(key: 'view') == 'list';
        listed = startListed;
      }
      if (protected && (initial || !await authenticate())) return;
      if (!ready) {
        cards = await Vault.load();
        sections = await Vault.sections(cards);
        owner = await Vault.name();
        premium = await Premium.stored();
        await refreshWidgets();
        ready = true;
      }
      if (protected && !await inFront()) return;
      locked = false;
      gate?.complete();
      gate = null;
      reveal();
      unawaited(checkPremium());
      unawaited(receive());
    } catch (_) {
      notify('Unable to open wallet. Check device security and try again.');
    } finally {
      setState(() => authenticating = false);
      // Something may have been shared or tapped while the prompt was open.
      unawaited(follow());
    }
  }

  Future<void> task(Future<void> Function() run) async {
    if (busy || locked) return;
    setState(() => busy = true);
    try {
      await run();
    } catch (_) {
      notify(
        'Could not complete the action. Check the file, passphrase or device settings.',
      );
    } finally {
      setState(() => busy = false);
      unawaited(receive());
    }
  }

  Future<void> refreshWidgets() async {
    try {
      await publishWidgets(cards);
    } catch (_) {
      notify('Could not update the widget. Reopen SimpanQR to try again.');
    }
  }

  Future<void> save(List<CardData> next) async {
    await Vault.save(next);
    final all = await Vault.sections(next);
    setState(() {
      cards = next;
      sections = all;
    });
    await refreshWidgets();
    HapticFeedback.selectionClick();
  }

  Future<bool> confirm(String title, String description, String action) async =>
      await showDialog<bool>(
        context: page,
        builder:
            (ctx) => AlertDialog(
              title: Text(title),
              content: Text(description),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(action),
                ),
              ],
            ),
      ) ??
      false;
  Future<Uint8List?> pick(bool gallery) async {
    final file = await outdoors(
      () => FilePicker.platform.pickFiles(
        type: gallery ? FileType.image : FileType.any,
        compressionQuality: 0,
      ),
    );
    if (file == null) return null;
    try {
      final f = File(file.files.single.path!);
      if (await f.length() > limit) throw const FormatException();
      return await f.readAsBytes();
    } finally {
      await FilePicker.platform.clearTemporaryFiles();
    }
  }

  static const unreadable =
      'Cannot read that file. Choose a local PNG or JPEG under 20 MiB.';

  Future<void> addImage(bool gallery) async {
    if (!await room()) return;
    final Uint8List? bytes;
    try {
      bytes = await pick(gallery);
    } catch (_) {
      notify(unreadable);
      return;
    }
    if (bytes != null) await addFrom(bytes, section);
  }

  /// Finds the codes in an image and opens the editor for each chosen one,
  /// starting in the [target] category.
  Future<void> addFrom(Uint8List bytes, Section target) async {
    final List<SymbolData> found;
    try {
      found = await compute(scan, bytes);
    } catch (_) {
      notify(
        'Cannot decode image. Use a still PNG or JPEG up to 16 megapixels.',
      );
      return;
    }
    await gate?.future;
    if (found.isEmpty) {
      notify('No readable QR. Try a clearer PNG or JPEG.');
      return;
    }
    // An image shared from another app has not been checked against the limit.
    if (!await room()) return;
    await gate?.future;
    final chosen = <int>{0};
    final free = space;
    if (found.length > 1) {
      chosen.clear();
      final ok = await showDialog<bool>(
        context: page,
        builder:
            (ctx) => StatefulBuilder(
              builder:
                  (ctx, refresh) => AlertDialog(
                    title: const Text('Select QR codes'),
                    scrollable: true,
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SourcePhoto(bytes, height: 200),
                        if (free < found.length)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              premium
                                  ? 'The wallet has room for $free more.'
                                  : 'The free version has room for $free more.',
                            ),
                          ),
                        for (var i = 0; i < found.length; i++)
                          CheckboxListTile(
                            value: chosen.contains(i),
                            secondary: Image.memory(found[i].png, width: 48),
                            title: Text(
                              found[i].text.isEmpty
                                  ? 'Code ${i + 1}'
                                  : found[i].text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onChanged:
                                chosen.length >= free && !chosen.contains(i)
                                    ? null
                                    : (v) => refresh(() {
                                      if (v == true) {
                                        chosen.add(i);
                                      } else {
                                        chosen.remove(i);
                                      }
                                    }),
                          ),
                      ],
                    ),
                    actions: [
                      FilledButton(
                        onPressed:
                            chosen.isEmpty
                                ? null
                                : () => Navigator.pop(ctx, true),
                        child: const Text('Continue'),
                      ),
                    ],
                  ),
            ),
      );
      if (ok != true) return;
    }
    for (final i in chosen) {
      final code = found[i];
      final duplicate =
          cards
              .where(
                (c) =>
                    c.code.words == code.words ||
                    (code.text.isNotEmpty && c.code.text == code.text),
              )
              .firstOrNull;
      final entry = await editor(
        page,
        CardData(code, '', '', cards.length % inks.length, section: target),
        fresh: true,
        photo: bytes,
        owner: owner ?? '',
        sections: sections,
        onNewSection: newSection,
        duplicate:
            duplicate == null
                ? null
                : '${duplicate.label} · ${duplicate.section.title}',
      );
      if (entry != null) {
        try {
          await Vault.savePhoto(entry.id, bytes);
        } catch (_) {
          notify('The card is saved, but its original image is not.');
        }
        await save([...cards, entry]);
        switchSection(entry.section, focus: entry.id);
      }
    }
  }

  /// The image that leaves the app, checked to still hold the same code.
  Future<Uint8List> export(CardData c) async {
    final png = await shareImage(c);
    await compute(verify, SymbolData(png, c.code.words, c.code.text));
    await gate?.future;
    return png;
  }

  Future<void> saveToGallery(CardData c) async {
    final png = await export(c);
    // Older phones ask for permission on top of the app.
    final saved = await outdoors(() => bridge.invokeMethod<bool>('save', png));
    // Kept short, because the message covers the buttons.
    if (saved == true) return notify('Saved to your gallery', seconds: 3);
    notify('Not saved. Allow photo or storage access in your device settings.');
  }

  Future<void> share(CardData c) async {
    final png = await export(c);
    final size = MediaQuery.sizeOf(page);
    final temp = await Directory.systemTemp.createTemp('simpanqr-');
    final file = File('${temp.path}/SimpanQR.png');
    try {
      await file.writeAsBytes(png, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          fileNameOverrides: ['SimpanQR.png'],
          sharePositionOrigin: Rect.fromLTWH(
            size.width / 2,
            size.height / 2,
            1,
            1,
          ),
        ),
      );
    } finally {
      if (await file.exists()) await file.delete();
      if (await temp.exists()) await temp.delete();
    }
  }

  Future<void> transfer(bool reading) async {
    final bytes = reading ? await pick(false) : null;
    if (reading && bytes == null) return;
    await gate?.future;
    String pass = '', repeat = '';
    final ok = await showDialog<bool>(
      context: page,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, refresh) => AlertDialog(
                  scrollable: true,
                  title: Text(reading ? 'Restore backup' : 'Encrypted backup'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!reading)
                        const Text(
                          'Use at least 12 characters. Lost passphrases cannot be recovered. Choose local storage.',
                        ),
                      for (int i = 0; i < (reading ? 1 : 2); i++)
                        TextField(
                          obscureText: true,
                          enableSuggestions: false,
                          autocorrect: false,
                          decoration: InputDecoration(
                            labelText:
                                i == 0 ? 'Passphrase' : 'Repeat passphrase',
                          ),
                          onChanged:
                              (v) => refresh(() {
                                if (i == 0) {
                                  pass = v;
                                } else {
                                  repeat = v;
                                }
                              }),
                        ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed:
                          pass.length < 12 || (!reading && pass != repeat)
                              ? null
                              : () => Navigator.pop(ctx, true),
                      child: const Text('Continue'),
                    ),
                  ],
                ),
          ),
    );
    if (ok != true) return;
    if (reading) {
      final incoming = await compute(restore, (bytes!, pass));
      await gate?.future;
      if (await confirm(
        'Replace wallet?',
        'Replace ${cards.length} entries with ${incoming.length} restored entries?',
        'Replace',
      ))
        await save(await Vault.named(incoming));
    } else {
      final data = await compute(backup, (cards, pass));
      await gate?.future;
      await outdoors(
        () =>
            FilePicker.platform.saveFile(fileName: 'SimpanQR.sqb', bytes: data),
      );
    }
  }

  List<CardData> get visible => arrange(inSection, sort: sort, stars: stars);

  Future<void> reorder() async {
    final order = inSection;
    final ok = await Navigator.push<bool>(
      page,
      MaterialPageRoute(
        builder:
            (ctx) => StatefulBuilder(
              builder:
                  (ctx, refresh) => Scaffold(
                    appBar: AppBar(
                      title: const Text('Drag to reorder'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Save'),
                        ),
                      ],
                    ),
                    body: ReorderableListView(
                      onReorder:
                          (a, b) => refresh(() {
                            final c = order.removeAt(a);
                            order.insert(b > a ? b - 1 : b, c);
                          }),
                      children: [
                        for (final c in order)
                          ListTile(
                            key: ValueKey(c.id),
                            leading: BankChip(styleFor(c)),
                            title: Text(c.label),
                            subtitle: c.bank.isEmpty ? null : Text(c.bank),
                            trailing: ReorderableDragStartListener(
                              index: order.indexOf(c),
                              child: const Icon(Icons.drag_handle),
                            ),
                          ),
                      ],
                    ),
                  ),
            ),
      ),
    );
    if (ok == true) {
      sort = 'Custom';
      var i = 0;
      await save([
        for (final c in cards) c.section == section ? order[i++] : c,
      ]);
    }
  }

  Future<void> settings(String action) async {
    switch (action) {
      case 'Enable lock':
      case 'Disable lock':
        if (await authenticate()) {
          await Vault.setLock(!protected);
          protected = !protected;
        } else {
          notify('Device verification was cancelled.');
        }
      case 'Back up':
        await transfer(false);
      case 'Restore':
        await transfer(true);
      case 'Display name':
        await changeName();
      case 'Categories':
        await manageSections();
      case 'Reorder':
        await reorder();
      case 'Premium':
        await offer();
      case 'About and privacy':
        await Navigator.push<void>(
          page,
          MaterialPageRoute(builder: (_) => const AboutPage()),
        );
      case 'Gallery':
        await addImage(true);
      case 'Files':
        await addImage(false);
    }
  }

  Future<Section?> newSection() async {
    final title = await askSection(page, sections);
    if (title == null) return null;
    // Adding Others again brings back the one that was deleted.
    final again =
        title.toLowerCase() == 'others' && !sections.contains(Section.others);
    final made =
        again ? Section(Section.others.id, title) : Section.named(title);
    final all = [...sections, made];
    await Vault.setSections(all);
    setState(() => sections = all);
    return made;
  }

  Future<void> renameSection(Section old) async {
    final title = await askSection(page, sections, current: old);
    if (title == null || title == old.title) return;
    final next = Section(old.id, title);
    await Vault.setSections([for (final s in sections) s == old ? next : s]);
    await save([
      for (final c in cards) c.section == old ? c.update(section: next) : c,
    ]);
    if (section == old) setState(() => section = next);
  }

  Future<void> moveSection(int from, int to) async {
    final all = [...sections];
    all.insert(to, all.removeAt(from));
    // Shown before it is stored, or the row would jump back for a moment.
    setState(() => sections = all);
    await Vault.setSections(all);
  }

  Future<void> deleteSection(Section old) async {
    final count = cards.where((c) => c.section == old).length;
    final target = sections.firstWhere(
      (s) => s == Section.others && s != old,
      orElse: () => Section.mine,
    );
    if (!await confirm(
      'Delete ${old.title}?',
      count == 0
          ? 'It has no cards.'
          : 'Its ${count == 1 ? 'card moves' : '$count cards move'} to ${target.title}.',
      'Delete',
    ))
      return;
    await save([
      for (final c in cards) c.section == old ? c.update(section: target) : c,
    ]);
    final all = [...sections]..remove(old);
    await Vault.setSections(all);
    setState(() => sections = all);
    if (section == old) switchSection(Section.mine);
  }

  Future<void> manageSections() => Navigator.push<void>(
    page,
    MaterialPageRoute(
      builder:
          (_) => SectionsPage(
            sections: () => sections,
            count: (s) => cards.where((c) => c.section == s).length,
            onAdd: newSection,
            onRename: renameSection,
            onMove: moveSection,
            onDelete: deleteSection,
          ),
    ),
  );

  Future<void> setName(String name) async {
    await Vault.setName(name);
    setState(() => owner = name);
  }

  Future<void> changeName() async {
    var name = owner ?? '';
    final ok = await showDialog<bool>(
      context: page,
      builder:
          (ctx) => AlertDialog(
            scrollable: true,
            title: const Text('Display name'),
            content: TextFormField(
              initialValue: name,
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                helperText:
                    'Fills in new cards under My QR. Existing cards stay the same.',
              ),
              onChanged: (s) => name = s,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save'),
              ),
            ],
          ),
    );
    if (ok == true) await setName(name.trim());
  }

  Future<void> star(CardData c) => task(
    () => save([
      for (final e in cards) e.id == c.id ? e.update(star: !e.favorite) : e,
    ]),
  );

  Future<void> edit(CardData current) async {
    var remove = false;
    Uint8List? photo;
    try {
      photo = await Vault.photo(current.id);
    } catch (_) {
      notify('Could not open the original image.');
    }
    await gate?.future;
    final edited = await editor(
      page,
      current,
      photo: photo,
      sections: sections,
      onNewSection: newSection,
      onDelete:
          () async =>
              remove = await confirm(
                'Delete this QR?',
                current.label,
                'Delete',
              ),
    );
    if (remove) {
      final items = visible;
      final at = items.indexWhere((c) => c.id == current.id);
      items.removeWhere((c) => c.id == current.id);
      if (items.isNotEmpty) active = items[at < 1 ? 0 : at - 1].id;
      await save([...cards]..removeWhere((c) => c.id == current.id));
    } else if (edited != null) {
      await save([for (final c in cards) c.id == current.id ? edited : c]);
      if (edited.section != section) {
        switchSection(edited.section, focus: edited.id);
      }
    }
  }

  Future<void> browse() async {
    final card = await Navigator.push<CardData>(
      page,
      MaterialPageRoute(
        builder:
            (_) => CardsPage(
              sections: sections,
              cards: () => cards,
              sort: sort,
              stars: stars,
              onFilter:
                  (order, favorites) => setState(() {
                    sort = order;
                    stars = favorites;
                  }),
              onStar: star,
            ),
      ),
    );
    if (card == null) return;
    if (card.section == section) {
      setState(() => active = card.id);
    } else {
      switchSection(card.section, focus: card.id);
    }
    present(card);
  }

  Future<void> sheet(String title, List<Widget> Function(BuildContext) rows) =>
      showModalBottomSheet<String>(
        context: page,
        isScrollControlled: true,
        useSafeArea: true,
        builder:
            (ctx) => SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 24, 12, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    ...rows(ctx),
                  ],
                ),
              ),
            ),
      ).then((action) async {
        if (action == 'Lock now') {
          setState(() {
            locked = true;
            gate ??= Completer<void>();
          });
        } else if (action != null) {
          await task(() => settings(action));
        }
      });

  Widget row(
    BuildContext ctx,
    IconData icon,
    String action, {
    String? note,
    bool enabled = true,
  }) => ListTile(
    enabled: enabled,
    leading: Icon(icon),
    title: Text(action, style: const TextStyle(fontSize: 17)),
    subtitle: note == null ? null : Text(note),
    onTap: () => Navigator.pop(ctx, action),
  );

  Future<void> add() async {
    if (await room()) await addSheet();
  }

  Future<void> addSheet() => sheet(
    'Add a QR code',
    (ctx) => [
      row(ctx, Icons.photo_outlined, 'Gallery', note: 'Pick from your photos'),
      row(ctx, Icons.folder_outlined, 'Files', note: 'Pick a PNG or JPEG'),
    ],
  );

  Future<void> menu() => sheet(
    'Wallet settings',
    (ctx) => [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: StatefulBuilder(
          builder:
              (_, refresh) => Track([
                for (final m in ThemeMode.values)
                  Pill(
                    const ['System', 'Light', 'Dark'][m.index],
                    m == mode,
                    () {
                      setState(() => mode = m);
                      refresh(() {});
                      Vault.storage.write(key: 'theme', value: m.name);
                    },
                  ),
              ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Text('Open wallet as', style: TextStyle(fontSize: 15)),
            ),
            StatefulBuilder(
              builder:
                  (_, refresh) => Track([
                    for (final rows in [false, true])
                      Pill(rows ? 'List' : 'Cards', rows == startListed, () {
                        setState(() => listed = startListed = rows);
                        refresh(() {});
                        Vault.storage.write(
                          key: 'view',
                          value: rows ? 'list' : 'cards',
                        );
                      }),
                  ]),
            ),
          ],
        ),
      ),
      if (Premium.sold)
        row(
          ctx,
          Icons.workspace_premium_outlined,
          'Premium',
          note: premium ? 'Active' : 'Save more codes and add more widgets',
        ),
      row(
        ctx,
        Icons.badge_outlined,
        'Display name',
        note: owner == null || owner!.isEmpty ? 'Not set' : owner,
      ),
      if (protected) row(ctx, Icons.lock_outline, 'Lock now'),
      row(
        ctx,
        protected ? Icons.lock_open_outlined : Icons.fingerprint,
        protected ? 'Disable lock' : 'Enable lock',
      ),
      row(
        ctx,
        Icons.label_outline_rounded,
        'Categories',
        note: 'Add, reorder, rename or delete',
      ),
      row(ctx, Icons.swap_vert, 'Reorder', enabled: inSection.length > 1),
      row(ctx, Icons.save_alt, 'Back up'),
      row(ctx, Icons.settings_backup_restore, 'Restore'),
      row(ctx, Icons.info_outline, 'About and privacy'),
    ],
  );

  Widget header(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
    child: Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final option in sections)
                  Reveal(
                    option == section,
                    MergeSemantics(
                      child: Semantics(
                        selected: option == section,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            foregroundColor: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: option == section ? 1 : .72),
                            textStyle: TextStyle(
                              fontSize: 22,
                              letterSpacing: -.4,
                              fontWeight:
                                  option == section
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                            ),
                          ),
                          onPressed:
                              option == section
                                  ? () {}
                                  : () => switchSection(option),
                          child: Text(option.title),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (cards.isNotEmpty)
          IconButton(
            tooltip: listed ? 'Show as cards' : 'Show as list',
            onPressed: () => setState(() => listed = !listed),
            icon: Icon(
              listed ? Icons.style_outlined : Icons.format_list_bulleted,
            ),
          ),
        if (cards.isNotEmpty)
          IconButton(
            tooltip: 'Search all cards',
            onPressed: browse,
            icon: const Icon(Icons.search),
          ),
        IconButton(
          tooltip: 'Wallet settings',
          onPressed: menu,
          icon: const Icon(Icons.tune),
        ),
      ],
    ),
  );

  Widget empty() {
    final filtered = inSection.isNotEmpty;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const Emblem(),
            const SizedBox(height: 28),
            Text(
              filtered
                  ? 'No matching codes'
                  : section.people
                  ? 'Who do you pay often?'
                  : section.custom
                  ? 'Nothing in ${section.title} yet'
                  : 'Your first QR goes here',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 28,
                height: 1.15,
                fontWeight: FontWeight.w800,
                letterSpacing: -.7,
              ),
            ),
            const SizedBox(height: 12),
            if (filtered)
              FilledButton(
                onPressed: clearFilters,
                child: const Text('Show all cards'),
              )
            else ...[
              Text(
                section.people
                    ? 'Add their QR below and label it with their name. Star frequent contacts to find them quickly.'
                    : section.custom
                    ? 'Add a QR code below, or move a card here from its Edit screen.'
                    : 'Add a PNG or JPEG from your photos or files. Your wallet stays on this device.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, height: 1.45),
              ),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final s in ['Gallery', 'Files'])
                    FilledButton.icon(
                      onPressed: () => task(() => settings(s)),
                      icon: Icon(
                        s == 'Gallery'
                            ? Icons.photo_outlined
                            : Icons.folder_outlined,
                      ),
                      label: Text(s),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void clearFilters() => setState(() => stars = false);

  Widget addButton(ColorScheme scheme) => IconButton(
    tooltip: 'Add a QR code',
    style: IconButton.styleFrom(
      fixedSize: const Size.square(64),
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
    ),
    onPressed: add,
    icon: const Icon(Icons.add, size: 30),
  );

  Widget rows(BuildContext context, List<CardData> items) => Column(
    children: [
      header(context),
      if (stars)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Favorites',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                tooltip: 'Clear filter',
                onPressed: clearFilters,
                icon: const Icon(Icons.close, size: 20),
              ),
            ],
          ),
        ),
      Expanded(
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            CardList(
              items,
              // Each category starts at its own top.
              key: ValueKey(section.id),
              current: active,
              onOpen: (c) {
                setState(() => active = c.id);
                present(c);
              },
              onAction: (c, action) {
                setState(() => active = c.id);
                switch (action) {
                  case 'Edit':
                    task(() => edit(c));
                  case 'Share':
                    task(() => share(c));
                  case 'Favorite':
                    star(c);
                }
              },
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: addButton(Theme.of(context).colorScheme),
            ),
          ],
        ),
      ),
    ],
  );

  /// Add stays in the middle, with equal buttons on both sides.
  Widget actions(BuildContext context, CardData current) {
    final scheme = Theme.of(context).colorScheme;
    Widget side(String text, IconData icon, VoidCallback run) => Expanded(
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 56),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
        ),
        onPressed: run,
        icon: Icon(icon),
        label: FittedBox(fit: BoxFit.scaleDown, child: Text(text)),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        spacing: 12,
        children: [
          side('Share', Icons.ios_share, () => task(() => share(current))),
          addButton(scheme),
          side('Edit', Icons.edit_outlined, () => task(() => edit(current))),
        ],
      ),
    );
  }

  Widget counter(List<CardData> items, int at) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: 'Previous card',
            onPressed:
                at == 0
                    ? null
                    : () => setState(() => active = items[at - 1].id),
            icon: const Icon(Icons.chevron_left),
          ),
          Flexible(
            child: Semantics(
              liveRegion: true,
              child: Text(
                '${at + 1} of ${items.length}${stars ? ' · Favorites' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (stars)
            IconButton(
              tooltip: 'Clear filter',
              onPressed: clearFilters,
              icon: const Icon(Icons.close, size: 20),
            ),
          IconButton(
            tooltip: 'Next card',
            onPressed:
                at == items.length - 1
                    ? null
                    : () => setState(() => active = items[at + 1].id),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  // Reads the theme from its own context, so it repaints when that changes.
  Widget home(BuildContext context) {
    final items = visible;
    final index = items.indexWhere((c) => c.id == active);
    final at = index < 0 ? 0 : index;
    final current = items.isEmpty ? null : items[at];
    final theme = Theme.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return AnnotatedRegion(
      value: bars(theme.brightness == Brightness.dark),
      child: Scaffold(
        body: AnimatedContainer(
          duration: Duration(milliseconds: calm(context) ? 0 : 450),
          curve: Curves.easeOut,
          color:
              current == null || listed
                  ? theme.colorScheme.surface
                  : wash(styleFor(current), theme.brightness),
          child: SafeArea(
            child: Stack(
              children: [
                AbsorbPointer(
                  absorbing: busy,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child:
                          current == null
                              ? Column(
                                children: [
                                  header(context),
                                  Expanded(child: empty()),
                                ],
                              )
                              : listed
                              ? rows(context, items)
                              : LayoutBuilder(
                                // Short or landscape screens scroll instead of
                                // shrinking the QR below a scannable size.
                                builder:
                                    (_, box) => SingleChildScrollView(
                                      child: SizedBox(
                                        height: max(
                                          box.maxHeight,
                                          500 + 100 * scale,
                                        ),
                                        child: Column(
                                          children: [
                                            header(context),
                                            Expanded(
                                              child: CardStack(
                                                items,
                                                current.id,
                                                (id) =>
                                                    setState(() => active = id),
                                                present,
                                                star,
                                              ),
                                            ),
                                            actions(context, current),
                                            counter(items, at),
                                          ],
                                        ),
                                      ),
                                    ),
                              ),
                    ),
                  ),
                ),
                if (busy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void present(CardData c) {
    final old = shown;
    final next =
        shown = MaterialPageRoute<void>(
          builder:
              (_) => Presentation(
                c,
                onShare: () => task(() => share(c)),
                onSave: () => task(() => saveToGallery(c)),
              ),
        );
    navigator.currentState!.push(next);
    if (old != null && old.isActive) navigator.currentState!.removeRoute(old);
  }

  Widget cover() => Material(
    child: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Emblem(),
              if (!hidden) ...[
                const SizedBox(height: 28),
                const Text(
                  'SimpanQR',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.2,
                  ),
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(240, 56),
                  ),
                  onPressed: authenticating ? null : () => unlock(),
                  icon: const Icon(Icons.lock),
                  label: const Text('Unlock SimpanQR'),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    navigatorKey: navigator,
    scaffoldMessengerKey: messenger,
    themeMode: mode,
    theme: susun(Brightness.light),
    darkTheme: susun(Brightness.dark),
    builder:
        (ctx, child) => Stack(
          children: [
            Offstage(offstage: locked || hidden, child: child!),
            if (locked || hidden) Positioned.fill(child: cover()),
          ],
        ),
    home: Builder(
      builder:
          (context) =>
              !ready
                  ? const Scaffold()
                  : owner == null
                  ? Welcome((name) => task(() => setName(name)))
                  : home(context),
    ),
  );
}
