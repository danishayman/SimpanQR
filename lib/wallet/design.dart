import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../vault/vault.dart';
import 'banks.dart';
import 'marks.dart';
import 'theme.dart';
import 'widgets.dart';

Widget qrImage(CardData item, {double? size, double radius = 18}) => Container(
  width: size,
  height: size,
  clipBehavior: Clip.antiAlias,
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    color: Colors.white,
  ),
  child: Image.memory(
    item.code.png,
    fit: BoxFit.contain,
    gaplessPlayback: true,
    filterQuality: FilterQuality.none,
    color: pink,
    colorBlendMode: BlendMode.lighten,
    semanticLabel:
        'QR for ${item.displayName.isEmpty ? item.label : item.displayName}',
  ),
);

/// The pink national-QR style frame of a bank's stand.
class StandFrame extends StatelessWidget {
  const StandFrame(this.card, {super.key, this.fit = false, this.text = 18});
  final CardData card;

  /// Shrink the QR to the available height instead of filling the width.
  final bool fit;
  final double text;
  @override
  Widget build(BuildContext context) {
    final national = isDuitNow(card);
    final qr = AspectRatio(aspectRatio: 1, child: qrImage(card, radius: 0));
    Widget line(InlineSpan span) =>
        FittedBox(fit: BoxFit.scaleDown, child: Text.rich(span, maxLines: 1));
    final bold = TextStyle(
      color: night,
      fontSize: text,
      height: 1.15,
      fontWeight: FontWeight.w800,
    );
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: pink,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            flex: fit ? 1 : 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (national)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: line(
                        TextSpan(
                          style: bold.copyWith(fontSize: text * .85),
                          children: duitNowLabel,
                        ),
                      ),
                    ),
                  Flexible(flex: fit ? 1 : 0, child: qr),
                  if (card.displayName.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: line(
                        TextSpan(text: card.displayName, style: bold),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (national)
            Padding(
              padding: const EdgeInsets.only(top: 7, bottom: 2),
              child: line(
                TextSpan(
                  text: 'MALAYSIA NATIONAL QR',
                  style: bold.copyWith(
                    color: Colors.white,
                    fontSize: text * .85,
                    letterSpacing: .4,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class WalletCard extends StatelessWidget {
  const WalletCard(this.card, this.onOpen, this.onStar, {super.key});
  final CardData card;
  final VoidCallback onOpen, onStar;
  @override
  Widget build(BuildContext context) {
    final style = styleFor(card);
    final stand = style.logo != null;
    final named = card.displayName.isNotEmpty;
    // A stand carries the display name in its frame and the label on its foot.
    final foot = MediaQuery.textScalerOf(context).scale(38) + 24;
    Text line(String text, TextStyle type) =>
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: type);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x52141028),
            blurRadius: 24,
            spreadRadius: -8,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: CustomPaint(
        painter: Backdrop(style, foot: stand ? foot : 0),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onOpen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.only(
                    left: stand ? 54 : 20,
                    right: 6,
                    top: 2,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child:
                            stand
                                ? BankMark(style, height: 36)
                                : const SizedBox(),
                      ),
                      IconButton(
                        tooltip: card.favorite ? 'Unfavorite' : 'Favorite',
                        onPressed: onStar,
                        icon: Icon(
                          card.favorite
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: style.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Center(
                      child:
                          stand
                              ? StandFrame(card, fit: true)
                              : AspectRatio(
                                aspectRatio: 1,
                                child: qrImage(card),
                              ),
                    ),
                  ),
                ),
                if (stand)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: SizedBox(
                      height: foot,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            line(
                              card.label,
                              TextStyle(
                                color: style.footInk,
                                fontSize: 18,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        line(
                          named ? card.displayName : card.label,
                          TextStyle(
                            color: style.ink,
                            fontSize: 28,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.7,
                          ),
                        ),
                        if (named) ...[
                          const SizedBox(height: 4),
                          line(
                            card.label,
                            TextStyle(color: style.ink, fontSize: 16),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SectionPicker extends StatelessWidget {
  const SectionPicker(
    this.section,
    this.select, {
    super.key,
    this.sections = Section.fixed,
  });
  final Section section;
  final List<Section> sections;
  final ValueChanged<Section> select;
  @override
  Widget build(BuildContext context) => Track(scroll: sections.length > 3, [
    for (final option in sections)
      Reveal(
        option == section,
        Pill(option.title, option == section, () => select(option)),
      ),
  ]);
}

/// The picture a QR came from.
class SourcePhoto extends StatelessWidget {
  const SourcePhoto(this.bytes, {super.key, this.height = 280});
  final Uint8List bytes;
  final double height;

  void enlarge(BuildContext context) => Navigator.push<void>(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder:
          (_) => Scaffold(
            appBar: AppBar(title: const Text('Original image')),
            body: SafeArea(
              child: InteractiveViewer(
                maxScale: 6,
                child: SizedBox.expand(
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.contain,
                    semanticLabel: 'Original image',
                  ),
                ),
              ),
            ),
          ),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Tooltip(
      message: 'Enlarge original image',
      child: GestureDetector(
        onTap: () => enlarge(context),
        child: SizedBox(
          height: height,
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
            cacheHeight:
                (height * MediaQuery.devicePixelRatioOf(context)).round(),
            semanticLabel: 'Original image',
          ),
        ),
      ),
    ),
  );
}

Future<CardData?> editor(
  BuildContext context,
  CardData card, {
  String? duplicate,
  bool fresh = false,
  Uint8List? photo,
  String owner = '',
  List<Section> sections = Section.fixed,
  Future<Section?> Function()? onNewSection,
  Future<bool> Function()? onDelete,
}) => Navigator.push<CardData>(
  context,
  MaterialPageRoute(
    fullscreenDialog: true,
    builder:
        (_) => EditorPage(
          card,
          duplicate,
          fresh,
          onDelete,
          photo: photo,
          owner: owner,
          sections: sections,
          onNewSection: onNewSection,
        ),
  ),
);

class EditorPage extends StatefulWidget {
  const EditorPage(
    this.card,
    this.duplicate,
    this.fresh,
    this.onDelete, {
    super.key,
    this.photo,
    this.owner = '',
    this.sections = Section.fixed,
    this.onNewSection,
  });
  final CardData card;
  final String? duplicate;
  final bool fresh;
  final Uint8List? photo;

  /// The user's own name, filled in on new cards under My QR.
  final String owner;
  final List<Section> sections;

  /// Asks for a name and keeps the new category. Null when cancelled.
  final Future<Section?> Function()? onNewSection;

  /// Asks for confirmation. The caller removes the card once this closes.
  final Future<bool> Function()? onDelete;
  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final card = widget.card;
  late var label = card.label, bank = card.bank, section = card.section;
  late var sections = widget.sections;
  late final displayName = TextEditingController(
    text:
        widget.fresh && section == Section.mine
            ? widget.owner
            : card.displayName,
  );

  /// What a new card's name was in the section that is not selected now.
  String otherName = '';

  /// A bank chosen by hand is never replaced by one named in the label.
  bool picked = false;

  @override
  void initState() {
    super.initState();
    picked = bank.isNotEmpty;
    // A name the app filled in is not a note, and would stay behind when the
    // bank changes.
    if (!widget.fresh && label == _name('', bank, card.displayName)) label = '';
    if (widget.fresh && section != Section.mine) otherName = widget.owner;
  }

  @override
  void dispose() {
    displayName.dispose();
    super.dispose();
  }

  void move(Section next) {
    if (next == section) return;
    final swap = (next == Section.mine) != (section == Section.mine);
    setState(() {
      section = next;
      // Your own name only belongs under My QR.
      if (!widget.fresh || !swap) return;
      final name = displayName.text;
      displayName.text = otherName;
      otherName = name;
    });
  }

  void rename(String text) => setState(() {
    label = text;
    if (!picked) bank = bankIn(text)?.name ?? '';
  });

  void pickBank(String name) => setState(() {
    bank = name;
    picked = true;
  });

  /// A card without notes takes the first name it has.
  static String _name(String notes, String bank, String displayName) => [
    notes.trim(),
    bank,
    displayName.trim(),
    'QR code',
  ].map((s) => fit(s, 80)).firstWhere((s) => s.isNotEmpty);

  String get title => _name(label, bank, displayName.text);

  void save() => Navigator.pop(
    context,
    card.update(
      name: title,
      bank: bank,
      displayName: fit(displayName.text.trim(), 240),
      section: section,
    ),
  );

  /// A choice beside the bank tiles, outlined like a chosen tile.
  Widget option(String text, bool chosen, VoidCallback onTap) {
    final scheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        selected: chosen,
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.onSurface,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              side: BorderSide(
                width: chosen ? 2.5 : 1.5,
                color: chosen ? scheme.primary : scheme.outline,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            onPressed: onTap,
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(text)),
          ),
        ),
      ),
    );
  }

  Widget preview() {
    final style = styleFor(card.update(bank: bank));
    final name = displayName.text.trim();
    TextStyle type(double size, FontWeight weight) =>
        TextStyle(color: style.ink, fontSize: size, fontWeight: weight);
    Widget line(String text, TextStyle style) =>
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: CustomPaint(
        painter: Backdrop(style),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(style.logo == null ? 0 : 5),
                decoration: BoxDecoration(
                  color: pink,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: qrImage(card, size: 100, radius: 10),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (style.name.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: BankMark(
                          style,
                          width: 150,
                          height: 28,
                          alignment: Alignment.centerLeft,
                        ),
                      ),
                    if (name.isNotEmpty || label.trim().isNotEmpty)
                      line(
                        name.isEmpty ? label.trim() : name,
                        type(22, FontWeight.w700),
                      ),
                    if (name.isNotEmpty && label.trim().isNotEmpty)
                      line(label.trim(), type(14, FontWeight.w400)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const heading = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);
    const gap = SizedBox(height: 20), small = SizedBox(height: 8);
    final unlisted = bank.isNotEmpty && !topBanks.contains(bank);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.fresh ? 'Add card' : 'Edit card'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: FilledButton(onPressed: save, child: const Text('Save')),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(child: Text('Keep in', style: heading)),
                      if (widget.onNewSection != null)
                        TextButton.icon(
                          onPressed: () async {
                            final made = await widget.onNewSection!();
                            if (made == null || !mounted) return;
                            sections = [...sections, made];
                            move(made);
                          },
                          icon: const Icon(Icons.add, size: 20),
                          label: const Text('New category'),
                        ),
                    ],
                  ),
                  if (widget.onNewSection == null) small,
                  SectionPicker(section, move, sections: sections),
                  gap,
                  const Text('Bank/e-wallet', style: heading),
                  small,
                  BankPicker(
                    bank,
                    pickBank,
                    more: [
                      option(
                        'Others',
                        bank.isEmpty && (picked || !widget.fresh),
                        () => pickBank(''),
                      ),
                      option(unlisted ? bank : 'See all', unlisted, () async {
                        FocusScope.of(context).unfocus();
                        final value = await chooseBank(context, bank);
                        if (value != null && mounted) pickBank(value);
                      }),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: displayName,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      labelText: 'Display name',
                      hintText: 'Optional',
                      helperText: 'Shown under the QR and when you share it',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  gap,
                  if (widget.duplicate != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        'Possible duplicate of “${widget.duplicate}”. Save a separate copy?',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  if (widget.photo != null) ...[
                    SourcePhoto(widget.photo!, height: 200),
                    gap,
                  ],
                  preview(),
                  gap,
                  TextFormField(
                    initialValue: label,
                    maxLength: 40,
                    decoration: InputDecoration(
                      labelText: 'Notes',
                      helperText:
                          hasWidgets
                              ? 'Shown on your cards and widgets, not when you share'
                              : 'Only you see this',
                      hintText:
                          section != Section.mine
                              ? 'For example, a name or nickname'
                              : 'Optional',
                    ),
                    onChanged: rename,
                  ),
                  if (!widget.fresh) ...[
                    gap,
                    const Divider(),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      shape: const Border(),
                      title: const Text('Decoded preview', style: heading),
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            card.code.text.isEmpty
                                ? 'Binary content'
                                : card.code.text,
                            textDirection: TextDirection.ltr,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (widget.onDelete != null)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.error,
                      ),
                      onPressed: () async {
                        if (await widget.onDelete!() && context.mounted)
                          Navigator.pop(context);
                      },
                      child: const Text('Delete card'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Presentation extends StatefulWidget {
  final CardData item;
  final VoidCallback? onShare, onSave;
  const Presentation(this.item, {super.key, this.onShare, this.onSave});
  @override
  State<Presentation> createState() => _PresentationState();
}

class _PresentationState extends State<Presentation>
    with WidgetsBindingObserver {
  /// Tapping a widget can replace one code with another. The one that closes
  /// must not dim the screen for the one that opened.
  static int open = 0;

  void brightness(bool on) async {
    try {
      await bridge.invokeMethod<void>('brightness', on);
    } on PlatformException {
      /* Presentation still works at system brightness. */
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    open++;
    brightness(true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      brightness(state == AppLifecycleState.resumed);
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (--open == 0) brightness(false);
    super.dispose();
  }

  // The private label stays off this screen, because other people look at it.
  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final style = styleFor(item);
    final stand = style.logo != null;
    return AnnotatedRegion(
      value: bars(style.ink.computeLuminance() > .5),
      child: Scaffold(
        backgroundColor: style.start,
        body: CustomPaint(
          painter: Backdrop(
            style,
            foot:
                widget.onShare == null
                    ? 0
                    : 96 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(stand ? 60 : 24, 8, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child:
                            stand
                                ? BankMark(style, height: 46)
                                : const SizedBox(),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        color: style.ink,
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children:
                              stand
                                  ? [StandFrame(item, text: 26)]
                                  : [
                                    AspectRatio(
                                      aspectRatio: 1,
                                      child: qrImage(item, radius: 22),
                                    ),
                                    if (item.displayName.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          12,
                                          28,
                                          12,
                                          8,
                                        ),
                                        child: Text(
                                          item.displayName,
                                          style: TextStyle(
                                            color: style.ink,
                                            fontSize: 38,
                                            height: 1.1,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -1.2,
                                          ),
                                        ),
                                      ),
                                  ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.onShare != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Row(
                        spacing: 10,
                        children: [
                          for (final (label, hint, icon, run) in [
                            (
                              'Save',
                              'Save to gallery',
                              Icons.download_rounded,
                              widget.onSave,
                            ),
                            (
                              'Share PNG',
                              'Share PNG',
                              Icons.ios_share,
                              widget.onShare,
                            ),
                          ])
                            if (run != null)
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: night,
                                    minimumSize: const Size.fromHeight(56),
                                  ),
                                  onPressed: run,
                                  icon: Icon(icon),
                                  label: Text(
                                    label,
                                    maxLines: 1,
                                    semanticsLabel: hint,
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
