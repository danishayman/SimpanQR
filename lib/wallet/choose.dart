import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import '../vault/vault.dart';
import 'banks.dart';
import 'marks.dart';
import 'premium.dart';
import 'theme.dart';
import 'widgets.dart';

const chooser = MethodChannel('my.simpan/choose');

/// The pop-up over the home screen, shown when a widget is dropped or edited.
class ChooseApp extends StatefulWidget {
  const ChooseApp({super.key});
  @override
  State<ChooseApp> createState() => _ChooseAppState();
}

class _ChooseAppState extends State<ChooseApp> with WidgetsBindingObserver {
  ThemeMode mode = ThemeMode.system;
  List<CardData>? cards;
  List<Section> sections = Section.fixed;
  int id = 0;
  Choice? choice;
  bool failed = false,
      verifying = false,
      saving = false,
      premium = false,
      taken = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // An unlocked or outdated list must not wait in the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && !verifying) close();
  }

  Future<void> close({bool done = false}) =>
      chooser.invokeMethod<void>('close', done);

  Future<void> load() async {
    setState(() => failed = false);
    try {
      final theme = await Vault.storage.read(key: 'theme');
      mode =
          ThemeMode.values.where((m) => m.name == theme).firstOrNull ??
          ThemeMode.system;
      if (await Vault.locked()) {
        verifying = true;
        try {
          if (!await LocalAuthentication().authenticate(
            localizedReason: 'Verify your identity to choose QR codes',
            options: const AuthenticationOptions(stickyAuth: true),
          )) {
            return await close();
          }
        } finally {
          verifying = false;
        }
      }
      final current = await chooser.invokeMapMethod<String, Object?>('current');
      id = current!['id'] as int;
      final before = current['choice'] as String?;
      if (before != null) choice = Choice.read(before);
      premium = await Premium.stored();
      if (!premium && before == null) {
        final placed = await bridge.invokeMapMethod<int, String>('widgets');
        taken = placed!.keys.any((other) => other != id);
      }
      final all = await Vault.load();
      sections = await Vault.sections(all);
      cards = all;
    } catch (_) {
      failed = true;
    }
    if (mounted) setState(() {});
  }

  Future<void> save() async {
    setState(() => saving = true);
    try {
      await publishWidget(id, choice!, cards!);
      await close(done: true);
    } catch (_) {
      if (mounted) {
        setState(() {
          failed = true;
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    // The platform route only selects this app. There is one page.
    initialRoute: '/',
    themeMode: mode,
    theme: susun(Brightness.light),
    darkTheme: susun(Brightness.dark),
    home: Builder(
      builder:
          (context) => PopScope(
            canPop: false,
            onPopInvokedWithResult: (_, _) => close(),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Semantics(
                    label: 'Cancel',
                    button: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: close,
                    ),
                  ),
                ),
                if (cards != null || failed)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: ChooseSheet(
                      cards: cards,
                      sections: sections,
                      choice: choice,
                      failed: failed,
                      premium: premium,
                      taken: taken,
                      onPremium: () => chooser.invokeMethod<void>('premium'),
                      onChanged: (next) => setState(() => choice = next),
                      onDone: saving ? null : save,
                      onRetry: load,
                      onClose: close,
                    ),
                  ),
              ],
            ),
          ),
    ),
  );
}

class ChooseSheet extends StatelessWidget {
  const ChooseSheet({
    super.key,
    required this.cards,
    required this.choice,
    required this.onChanged,
    required this.onDone,
    required this.onRetry,
    required this.onClose,
    this.sections = Section.fixed,
    this.failed = false,
    this.premium = true,
    this.taken = false,
    this.onPremium,
  });

  /// Null when the wallet could not be opened.
  final List<CardData>? cards;
  final List<Section> sections;
  final Choice? choice;
  final bool failed;

  /// The free version has one widget, which shows one code. [taken] means that
  /// this would be a second one.
  final bool premium, taken;
  final VoidCallback? onPremium;
  final ValueChanged<Choice> onChanged;
  final VoidCallback? onDone;
  final VoidCallback onRetry, onClose;

  @override
  Widget build(BuildContext context) {
    final all = cards ?? const <CardData>[];
    // A choice made with Premium has to be narrowed down to one code.
    final now = premium || choice?.ids.length == 1 ? choice : null;
    final picked = now?.ids ?? const <String>{};
    final ready = now != null && now.from(all).isNotEmpty;
    final full = !failed && all.isNotEmpty && taken;
    final quiet = Theme.of(context).colorScheme.onSurfaceVariant;
    const heading = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);

    Widget group(IconData icon, String title, Choice option) {
      final count = option.from(all).length;
      final chosen = '$choice' == '$option';
      return ListTile(
        enabled: count > 0,
        selected: chosen,
        leading: Icon(icon),
        title: Text(title, style: const TextStyle(fontSize: 17)),
        subtitle: Text(
          count == 0
              ? 'None yet'
              : count == 1
              ? '1 code'
              : '$count codes',
        ),
        trailing: Icon(
          chosen ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        ),
        onTap: () => onChanged(option),
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 600,
        maxHeight: MediaQuery.sizeOf(context).height * .85,
      ),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(8, 24, 8, 0),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Text(
                        full
                            ? 'You already have a widget'
                            : 'What should this widget show?',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (!failed && all.isNotEmpty && !full)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Text(
                          'Anyone who sees your home screen can scan these and see their notes and names, even while SimpanQR is locked.',
                          style: TextStyle(color: quiet, fontSize: 14),
                        ),
                      ),
                    if (failed || all.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          failed
                              ? 'Could not open the wallet. Try again.'
                              : 'There are no QR codes yet. Open SimpanQR and add one first.',
                          style: const TextStyle(fontSize: 16, height: 1.45),
                        ),
                      )
                    else if (full)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'The free version has one widget. Edit or remove that one, or get Premium to add as many as you like.',
                          style: TextStyle(fontSize: 16, height: 1.45),
                        ),
                      )
                    else if (!premium) ...[
                      for (final c in all)
                        ListTile(
                          selected: picked.contains(c.id),
                          leading: BankChip(styleFor(c)),
                          title: Text(
                            c.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(c.section.title),
                          trailing: Icon(
                            picked.contains(c.id)
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                          ),
                          onTap: () => onChanged(Choice.only({c.id})),
                        ),
                      ListTile(
                        leading: const Icon(Icons.workspace_premium_outlined),
                        title: const Text('Show several codes'),
                        subtitle: const Text(
                          'Favorites, categories and more widgets with Premium',
                        ),
                        onTap: onPremium,
                      ),
                    ] else ...[
                      group(
                        Icons.star_outline_rounded,
                        'Favorites',
                        const Choice.favorites(),
                      ),
                      for (final s in sections)
                        group(
                          s == Section.mine
                              ? Icons.qr_code_2_rounded
                              : s == Section.others
                              ? Icons.people_outline_rounded
                              : Icons.label_outline_rounded,
                          s.title,
                          Choice.of(s),
                        ),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: Text('Or pick QR codes', style: heading),
                      ),
                      for (final c in all)
                        CheckboxListTile(
                          value: picked.contains(c.id),
                          secondary: BankChip(styleFor(c)),
                          title: Text(
                            c.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(c.section.title),
                          onChanged:
                              (on) => onChanged(
                                Choice.only(
                                  on == true
                                      ? {...picked, c.id}
                                      : ({...picked}..remove(c.id)),
                                ),
                              ),
                        ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 56),
                  ),
                  onPressed:
                      failed
                          ? onRetry
                          : all.isEmpty
                          ? onClose
                          : full
                          ? onPremium
                          : ready
                          ? onDone
                          : null,
                  child: Text(
                    failed
                        ? 'Try again'
                        : all.isEmpty
                        ? 'Close'
                        : full
                        ? 'See Premium'
                        : 'Show in widget',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
