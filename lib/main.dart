import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:share_plus/share_plus.dart';
import 'scanner/scan.dart';
import 'vault/vault.dart';
import 'wallet/design.dart';
import 'wallet/banks.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode) {
    FlutterError.onError = (_) {};
    PlatformDispatcher.instance.onError = (_, __) => true;
  }
  runApp(const Wallet());
}

class Wallet extends StatefulWidget {
  const Wallet({super.key});
  @override
  State<Wallet> createState() => _WalletState();
}

class _WalletState extends State<Wallet> with WidgetsBindingObserver {
  final navigator = GlobalKey<NavigatorState>();
  final messenger = GlobalKey<ScaffoldMessengerState>();
  final search = TextEditingController();
  final auth = LocalAuthentication();
  List<CardData> cards = [];
  String query = '', sort = 'Custom', category = 'All';
  bool stars = false,
      locked = true,
      protected = true,
      busy = false,
      authenticating = false,
      hidden = false,
      ready = false;
  ThemeMode mode = ThemeMode.system;
  String? active;
  Section section = Section.mine;
  List<CardData> get inSection =>
      cards.where((c) => c.section == section).toList();
  void switchSection(Section next, {String? focus}) {
    FocusManager.instance.primaryFocus?.unfocus();
    search.clear();
    setState(() {
      section = next;
      active = focus;
      query = '';
      stars = false;
      category = 'All';
      sort = 'Custom';
    });
  }

  Completer<void>? gate;
  BuildContext get page => navigator.currentState!.overlay!.context;
  void notify(String text) {
    messenger.currentState
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(text), duration: const Duration(seconds: 8)),
      );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unlock(initial: true);
    });
  }

  @override
  void dispose() {
    search.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      hidden = state != AppLifecycleState.resumed;
      if ((state == AppLifecycleState.paused ||
              state == AppLifecycleState.hidden) &&
          protected &&
          !authenticating) {
        locked = true;
        gate ??= Completer<void>();
      }
    });
  }

  Future<bool> authenticate() async {
    authenticating = true;
    try {
      return await auth.authenticate(
        localizedReason: 'Verify your identity for SimpanQR',
        options: const AuthenticationOptions(stickyAuth: true),
      );
    } finally {
      authenticating = false;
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
      }
      if (protected && (initial || !await authenticate())) return;
      if (!ready) {
        cards = await Vault.load();
        try {
          await Vault.publish(cards);
        } catch (_) {
          notify('Widgets unavailable. Check App Group configuration.');
        }
        ready = true;
      }
      if (hidden && protected) return;
      locked = false;
      gate?.complete();
      gate = null;
    } catch (_) {
      notify('Unable to open wallet. Check device security and try again.');
    } finally {
      setState(() => authenticating = false);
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
    }
  }

  Future<void> save(List<CardData> next) async {
    await Vault.save(cards, next);
    setState(() {
      cards = next;
      if (!inSection.any((c) => c.category == category)) category = 'All';
    });
    try {
      await Vault.publish(cards);
    } catch (_) {
      notify('Wallet saved. Reopen to refresh widgets.');
    }
    HapticFeedback.selectionClick();
  }

  Future<bool> confirm(String title, String description) async =>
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
                  child: const Text('Continue'),
                ),
              ],
            ),
      ) ??
      false;
  Future<Uint8List?> pick(bool gallery) async {
    final file = await FilePicker.platform.pickFiles(
      type: gallery ? FileType.image : FileType.any,
      compressionQuality: 0,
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

  Future<void> addImage(bool gallery) async {
    final Uint8List? bytes;
    try {
      bytes = await pick(gallery);
    } catch (_) {
      notify('Cannot read that file. Choose a local PNG or JPEG under 20 MiB.');
      return;
    }
    if (bytes == null) return;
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
    final chosen = <int>{0};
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
                                (v) => refresh(() {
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
        CardData(
          code,
          '',
          section == Section.others ? 'People' : 'Other',
          cards.length % inks.length,
          section: section,
        ),
        fresh: true,
        duplicate:
            duplicate == null
                ? null
                : '${duplicate.label} · ${duplicate.section.title}',
      );
      if (entry != null) {
        await save([...cards, entry]);
        switchSection(entry.section, focus: entry.id);
      }
    }
  }

  Future<void> share(CardData c) async {
    final png = await shareImage(c);
    await compute(verify, SymbolData(png, c.code.words, c.code.text));
    await gate?.future;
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
        'Replace ${cards.length} entries with ${incoming.length} restored entries? All widget permissions will be cleared.',
      ))
        await save(incoming);
    } else {
      final data = await compute(backup, (cards, pass));
      await gate?.future;
      await FilePicker.platform.saveFile(fileName: 'SimpanQR.sqb', bytes: data);
    }
  }

  List<CardData> get visible {
    final items =
        inSection
            .where(
              (c) =>
                  (!stars || c.favorite) &&
                  (category == 'All' || category == c.category) &&
                  '${c.label} ${c.category} ${c.bank} ${c.displayName}'
                      .toLowerCase()
                      .contains(query.toLowerCase()),
            )
            .toList();
    if (sort == 'Name')
      items.sort(
        (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
      );
    if (sort == 'Newest') items.sort((a, b) => b.created.compareTo(a.created));
    return items;
  }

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
                            leading: Icon(
                              Icons.wallet,
                              color: styleFor(c).start,
                            ),
                            title: Text(c.label),
                            subtitle: Text(
                              c.bank.isEmpty ? c.category : c.bank,
                            ),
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
      case 'Theme':
        setState(() => mode = ThemeMode.values[(mode.index + 1) % 3]);
        await Vault.storage.write(key: 'theme', value: mode.name);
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
      case 'Reorder':
        await reorder();
      case 'Gallery':
        await addImage(true);
      case 'Files':
        await addImage(false);
    }
  }

  Widget home() {
    final items = visible;
    final index = items.indexWhere((c) => c.id == active);
    final current = items.isEmpty ? null : items[index < 0 ? 0 : index];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SimpanQR',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -1),
        ),
        leading: const Icon(Icons.wallet_rounded),
        actions: [
          if (protected)
            IconButton(
              tooltip: 'Lock now',
              onPressed:
                  () => setState(() {
                    locked = true;
                    gate ??= Completer<void>();
                  }),
              icon: const Icon(Icons.lock_outline),
            ),
          PopupMenuButton<String>(
            tooltip: 'Wallet settings',
            onSelected: (v) => task(() => settings(v)),
            itemBuilder:
                (_) => [
                  for (final s in [
                    'Theme',
                    protected ? 'Disable lock' : 'Enable lock',
                    'Reorder',
                    'Back up',
                    'Restore',
                  ])
                    PopupMenuItem(
                      value: s,
                      child: Text(s == 'Theme' ? 'Theme · ${mode.name}' : s),
                    ),
                ],
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            AbsorbPointer(
              absorbing: busy,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: SectionPicker(section, switchSection),
                      ),
                      if (inSection.isNotEmpty) ...[
                        TextField(
                          controller: search,
                          decoration: InputDecoration(
                            hintText:
                                section == Section.mine
                                    ? 'Search my codes'
                                    : 'Search people',
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: PopupMenuButton<String>(
                              tooltip: 'Sort',
                              icon: const Icon(Icons.sort),
                              onSelected: (v) => setState(() => sort = v),
                              itemBuilder:
                                  (_) => [
                                    for (final s in [
                                      'Custom',
                                      'Name',
                                      'Newest',
                                    ])
                                      CheckedPopupMenuItem(
                                        value: s,
                                        checked: sort == s,
                                        child: Text(s),
                                      ),
                                  ],
                            ),
                          ),
                          onChanged: (v) => setState(() => query = v),
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              FilterChip(
                                label: const Text('★ Favorites'),
                                selected: stars,
                                onSelected: (v) => setState(() => stars = v),
                              ),
                              for (final s in {
                                'All',
                                ...inSection.map((c) => c.category),
                              })
                                Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: ChoiceChip(
                                    label: Text(s),
                                    selected: s == category,
                                    onSelected:
                                        (_) => setState(() => category = s),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                      if (current == null)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 64,
                            horizontal: 16,
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.qr_code_2_rounded,
                                size: 96,
                                color: Theme.of(page).colorScheme.primary,
                              ),
                              const SizedBox(height: 18),
                              Text(
                                inSection.isEmpty
                                    ? (section == Section.others
                                        ? 'Who do you pay often?'
                                        : 'Your first QR goes here')
                                    : 'No matching codes',
                                textAlign: TextAlign.center,
                                style: Theme.of(page).textTheme.headlineSmall,
                              ),
                              if (inSection.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(
                                    section == Section.others
                                        ? 'Add their QR below and label it with their name. Star frequent contacts to find them quickly.'
                                        : 'Add a PNG or JPEG from your photos or files. Your wallet stays on this device.',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                            ],
                          ),
                        )
                      else ...[
                        SizedBox(
                          height: (MediaQuery.sizeOf(page).height * .46).clamp(
                            310,
                            460,
                          ),
                          child: Deck(
                            items,
                            current.id,
                            (id) => setState(() => active = id),
                            (c) => Navigator.push(
                              page,
                              MaterialPageRoute(
                                builder: (_) => Presentation(c),
                              ),
                            ),
                            (c) => task(
                              () => save([
                                for (final e in cards)
                                  e == c ? e.update(star: !e.favorite) : e,
                              ]),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            '${items.indexOf(current) + 1}  /  ${items.length}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 4,
                          children: [
                            FilledButton.icon(
                              onPressed: () => task(() => share(current)),
                              icon: const Icon(Icons.ios_share),
                              label: const Text('Share PNG'),
                            ),
                            IconButton(
                              tooltip: 'Edit',
                              onPressed:
                                  () => task(() async {
                                    final edited = await editor(page, current);
                                    if (edited != null) {
                                      await save([
                                        for (final c in cards)
                                          c == current ? edited : c,
                                      ]);
                                      if (edited.section != section)
                                        switchSection(
                                          edited.section,
                                          focus: edited.id,
                                        );
                                    }
                                  }),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: 'Delete',
                              onPressed:
                                  () => task(() async {
                                    if (await confirm(
                                      'Delete this QR?',
                                      current.label,
                                    ))
                                      await save([...cards]..remove(current));
                                  }),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 22),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 10,
                        children: [
                          for (final s in ['Gallery', 'Files'])
                            OutlinedButton.icon(
                              onPressed: () => task(() => settings(s)),
                              icon: Icon(
                                s == 'Gallery'
                                    ? Icons.add_photo_alternate_outlined
                                    : Icons.folder_outlined,
                              ),
                              label: Text(s),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff006859),
        brightness: b,
      ),
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: navigator,
      scaffoldMessengerKey: messenger,
      themeMode: mode,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      builder:
          (ctx, child) => Stack(
            children: [
              Offstage(offstage: locked || hidden, child: child!),
              if (locked || hidden)
                Positioned.fill(
                  child: Material(
                    child: Center(
                      child:
                          hidden
                              ? const Icon(Icons.wallet)
                              : FilledButton.icon(
                                onPressed:
                                    authenticating ? null : () => unlock(),
                                icon: const Icon(Icons.lock),
                                label: const Text('Unlock SimpanQR'),
                              ),
                    ),
                  ),
                ),
            ],
          ),
      home: Builder(builder: (_) => ready ? home() : const Scaffold()),
    );
  }
}

class Deck extends StatefulWidget {
  final List<CardData> items;
  final String current;
  final ValueChanged<String> changed;
  final ValueChanged<CardData> open, star;
  Deck(this.items, this.current, this.changed, this.open, this.star)
    : super(key: ValueKey(items.map((e) => e.id).join()));
  @override
  State<Deck> createState() => _DeckState();
}

class _DeckState extends State<Deck> {
  late final controller = PageController(
    initialPage: widget.items.indexWhere((e) => e.id == widget.current),
    viewportFraction: .94,
    keepPage: false,
  );
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageView.builder(
    controller: controller,
    allowImplicitScrolling: true,
    itemCount: widget.items.length,
    onPageChanged: (i) {
      HapticFeedback.selectionClick();
      widget.changed(widget.items[i].id);
    },
    itemBuilder: (_, i) {
      final c = widget.items[i];
      return AnimatedScale(
        duration: const Duration(milliseconds: 180),
        scale: c.id == widget.current ? 1 : .95,
        child: WalletCard(c, () => widget.open(c), () => widget.star(c)),
      );
    },
  );
}
