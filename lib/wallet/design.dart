import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../vault/vault.dart';
import 'banks.dart';
import 'marks.dart';
import 'theme.dart';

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
                                : line(
                                  card.category,
                                  TextStyle(
                                    color: style.ink,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 18,
                                  ),
                                ),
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
                            line(
                              card.category,
                              TextStyle(
                                color: style.footInk,
                                fontSize: 14,
                                height: 1.2,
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
                        const SizedBox(height: 4),
                        line(
                          named
                              ? '${card.label} · ${card.category}'
                              : card.category,
                          TextStyle(color: style.ink, fontSize: 16),
                        ),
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
  const SectionPicker(this.section, this.select, {super.key});
  final Section section;
  final ValueChanged<Section> select;
  @override
  Widget build(BuildContext context) => Track([
    for (final option in Section.values)
      Pill(option.title, option == section, () => select(option)),
  ]);
}

Future<CardData?> editor(
  BuildContext context,
  CardData card, {
  String? duplicate,
  bool fresh = false,
  Future<bool> Function()? onDelete,
}) => Navigator.push<CardData>(
  context,
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => EditorPage(card, duplicate, fresh, onDelete),
  ),
);

class EditorPage extends StatefulWidget {
  const EditorPage(
    this.card,
    this.duplicate,
    this.fresh,
    this.onDelete, {
    super.key,
  });
  final CardData card;
  final String? duplicate;
  final bool fresh;

  /// Asks for confirmation. The caller removes the card once this closes.
  final Future<bool> Function()? onDelete;
  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final card = widget.card;
  late var label = card.label,
      category = card.category,
      bank = card.bank,
      displayName = card.displayName;
  late var color = card.color;
  late var section = card.section;
  late final selected = card.playlists.toSet();

  void save() => Navigator.pop(
    context,
    card.update(
      name: label.trim(),
      bank: bank,
      displayName: displayName.trim(),
      section: section,
      group: category.trim().isEmpty ? 'Other' : category.trim(),
      shade: color,
      lists: selected.toList(),
    ),
  );

  Widget preview() {
    final style = styleFor(card.update(bank: bank, shade: color));
    final name = displayName.trim();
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
                    line(category, type(14, FontWeight.w400)),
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
    final quiet = TextStyle(color: scheme.onSurfaceVariant, fontSize: 14);
    const heading = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);
    const gap = SizedBox(height: 20), small = SizedBox(height: 8);
    final chosen = styleFor(card.update(bank: bank, shade: color));
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.fresh ? 'Add card' : 'Edit card'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: label.trim().isEmpty ? null : save,
              child: Text(widget.duplicate == null ? 'Save' : 'Keep both'),
            ),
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
                  if (widget.duplicate != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        'Possible duplicate of “${widget.duplicate}”. Save a separate copy?',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  preview(),
                  gap,
                  TextFormField(
                    initialValue: label,
                    maxLength: 40,
                    decoration: InputDecoration(
                      labelText: 'Label',
                      helperText:
                          'Private. Left out of fullscreen and shared PNGs.',
                      hintText:
                          section == Section.others ? 'Name or nickname' : null,
                    ),
                    onChanged: (s) => setState(() => label = s),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: displayName,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      labelText: 'Display name',
                      hintText: 'Optional',
                      helperText:
                          'Visible in fullscreen and shared PNGs. Does not change the recipient.',
                    ),
                    onChanged: (s) => setState(() => displayName = s),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: category,
                    maxLength: 24,
                    decoration: const InputDecoration(labelText: 'Category'),
                    onChanged: (s) => setState(() => category = s),
                  ),
                  small,
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Bank or e-wallet', style: heading),
                    subtitle: Text(bank.isEmpty ? 'Custom color' : bank),
                    leading: BankChip(chosen),
                    trailing: const Icon(Icons.expand_more),
                    onTap: () async {
                      FocusScope.of(context).unfocus();
                      final value = await chooseBank(context, bank);
                      if (value != null && mounted)
                        setState(() => bank = value);
                    },
                  ),
                  if (bank.isEmpty)
                    Wrap(
                      children: [
                        for (var i = 0; i < inks.length; i++)
                          IconButton(
                            tooltip:
                                const [
                                  'Jade',
                                  'Blue',
                                  'Berry',
                                  'Violet',
                                  'Copper',
                                  'Slate',
                                ][i],
                            isSelected: i == color,
                            onPressed: () => setState(() => color = i),
                            icon: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: inks[i],
                                shape: BoxShape.circle,
                                border: Border.all(color: scheme.outline),
                              ),
                              child:
                                  i == color
                                      ? const Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 20,
                                      )
                                      : null,
                            ),
                          ),
                      ],
                    ),
                  gap,
                  const Text('Keep in', style: heading),
                  small,
                  SectionPicker(
                    section,
                    (value) => setState(() {
                      if (section != value) selected.clear();
                      section = value;
                    }),
                  ),
                  if (card.playlists.isNotEmpty && section != card.section)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Moving this code clears widget access. Select playlists below to allow it again.',
                        style: quiet,
                      ),
                    ),
                  gap,
                  const Text('Home screen widgets', style: heading),
                  small,
                  Track([
                    for (var i = 0; i < lists.length; i++)
                      Pill(
                        lists[i],
                        selected.contains(i),
                        () => setState(
                          () =>
                              selected.contains(i)
                                  ? selected.remove(i)
                                  : selected.add(i),
                        ),
                      ),
                  ]),
                  small,
                  Text(
                    'Selected playlists expose this QR outside the lock. Anyone who sees the widget can scan it.',
                    style: quiet,
                  ),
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
  final VoidCallback? onShare;
  const Presentation(this.item, {super.key, this.onShare});
  @override
  State<Presentation> createState() => _PresentationState();
}

class _PresentationState extends State<Presentation>
    with WidgetsBindingObserver {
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
    brightness(true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      brightness(state == AppLifecycleState.resumed);
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    brightness(false);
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
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: night,
                          minimumSize: const Size.fromHeight(56),
                        ),
                        onPressed: widget.onShare,
                        icon: const Icon(Icons.ios_share),
                        label: const Text('Share PNG'),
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
