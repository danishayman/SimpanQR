import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../vault/vault.dart';

import 'banks.dart';

Widget qrImage(CardData item, {double? size}) => Container(
  width: size,
  height: size,
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(12),
    color: pink,
  ),
  padding: const EdgeInsets.all(5),
  child: Image.memory(
    item.code.png,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.none,
    color: pink,
    colorBlendMode: BlendMode.lighten,
    semanticLabel:
        'QR for ${item.displayName.isEmpty ? item.label : item.displayName}',
  ),
);

class WalletCard extends StatelessWidget {
  const WalletCard(this.card, this.onOpen, this.onStar, {super.key});
  final CardData card;
  final VoidCallback onOpen, onStar;
  @override
  Widget build(BuildContext context) {
    final style = styleFor(card);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 5),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(28)),
      child: CustomPaint(
        painter: Backdrop(style),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 12, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        style.name.isEmpty
                            ? Icons.wallet_outlined
                            : Icons.account_balance_rounded,
                        color: style.ink,
                        size: 20,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          style.name.isEmpty ? card.category : style.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: style.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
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
                  Expanded(
                    child: Center(
                      child: AspectRatio(aspectRatio: 1, child: qrImage(card)),
                    ),
                  ),
                  if (card.displayName.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        card.displayName,
                        style: TextStyle(
                          color: style.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          card.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: card.displayName.isEmpty ? 19 : 13,
                            fontWeight: FontWeight.w600,
                            color: style.ink,
                          ),
                        ),
                      ),
                      Icon(Icons.open_in_full, size: 18, color: style.ink),
                    ],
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

class DisplayPanel extends StatelessWidget {
  const DisplayPanel(this.item, {super.key, this.compact = false});
  final CardData item;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final style = styleFor(item);
    return CustomPaint(
      painter: compact ? Backdrop(style) : null,
      child: Padding(
        padding: EdgeInsets.all(compact ? 12 : 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (style.name.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: compact ? 8 : 24),
                child: Text(
                  style.name,
                  style: TextStyle(
                    color: style.ink,
                    fontSize: compact ? 16 : 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            Center(
              child:
                  compact
                      ? qrImage(item, size: 96)
                      : ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: qrImage(item),
                        ),
                      ),
            ),
            if (item.displayName.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: compact ? 8 : 22),
                child: Text(
                  item.displayName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: style.ink,
                    fontSize: compact ? 14 : 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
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
  Widget build(BuildContext context) => SegmentedButton<Section>(
    expandedInsets: EdgeInsets.zero,
    showSelectedIcon: false,
    segments: [
      for (final option in Section.values)
        ButtonSegment(
          value: option,
          label: Text(option.title, textAlign: TextAlign.center),
        ),
    ],
    selected: {section},
    onSelectionChanged: (value) => select(value.single),
  );
}

Future<CardData?> editor(
  BuildContext context,
  CardData card, {
  String? duplicate,
  bool fresh = false,
}) {
  var label = card.label, category = card.category, color = card.color;
  var section = card.section;
  var bank = card.bank, displayName = card.displayName;
  final selected = card.playlists.toSet();
  return showDialog<CardData>(
    context: context,
    builder:
        (ctx) => StatefulBuilder(
          builder:
              (ctx, refresh) => AlertDialog(
                title: Text(fresh ? 'Add to wallet' : 'Edit code'),
                scrollable: true,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (duplicate != null)
                      Text(
                        'Possible duplicate of “$duplicate”. Save a separate copy?',
                      ),
                    SizedBox(
                      width: 320,
                      child: SectionPicker(
                        section,
                        (value) => refresh(() {
                          if (section != value) selected.clear();
                          section = value;
                        }),
                      ),
                    ),
                    if (card.playlists.isNotEmpty && section != card.section)
                      const Text(
                        'Moving this code clears widget access. Select playlists below to allow it again.',
                      ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: DisplayPanel(
                        card.update(
                          bank: bank,
                          displayName: displayName.trim(),
                          shade: color,
                        ),
                        compact: true,
                      ),
                    ),
                    TextFormField(
                      initialValue: label,
                      maxLength: 40,
                      decoration: InputDecoration(
                        labelText: 'Label',
                        helperText: 'Private wallet label',
                        hintText:
                            section == Section.others
                                ? 'Name or nickname'
                                : null,
                      ),
                      onChanged: (s) => refresh(() => label = s),
                    ),
                    TextFormField(
                      initialValue: displayName,
                      maxLength: 80,
                      decoration: const InputDecoration(
                        labelText: 'Display name',
                        hintText: 'Optional',
                        helperText:
                            'Visible in fullscreen and shared PNGs. Does not change the recipient.',
                        helperMaxLines: 4,
                      ),
                      onChanged: (value) => refresh(() => displayName = value),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Bank or e-wallet'),
                      subtitle: Text(bank.isEmpty ? 'Custom color' : bank),
                      leading: const Icon(Icons.account_balance_outlined),
                      trailing: const Icon(Icons.expand_more),
                      onTap: () async {
                        FocusScope.of(ctx).unfocus();
                        final value = await chooseBank(ctx, bank);
                        if (value != null && ctx.mounted)
                          refresh(() => bank = value);
                      },
                    ),
                    TextFormField(
                      initialValue: category,
                      maxLength: 24,
                      decoration: const InputDecoration(labelText: 'Category'),
                      onChanged: (s) => category = s,
                    ),
                    if (bank.isEmpty)
                      Wrap(
                        children: [
                          for (var i = 0; i < inks.length; i++)
                            IconButton(
                              tooltip:
                                  [
                                    'Jade',
                                    'Blue',
                                    'Berry',
                                    'Violet',
                                    'Copper',
                                    'Slate',
                                  ][i],
                              onPressed: () => refresh(() => color = i),
                              icon: Icon(
                                i == color ? Icons.check_circle : Icons.circle,
                                color: inks[i],
                                size: 32,
                              ),
                            ),
                        ],
                      ),
                    ExpansionTile(
                      title: const Text('Decoded preview'),
                      children: [
                        Text(
                          card.code.text.isEmpty
                              ? 'Binary content'
                              : card.code.text,
                          textDirection: TextDirection.ltr,
                        ),
                      ],
                    ),
                    const Divider(),
                    const Text(
                      'Widget playlists',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const Text(
                      'Selected playlists expose this QR outside the lock. Anyone who sees the widget can scan it.',
                    ),
                    for (var i = 0; i < lists.length; i++)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(lists[i]),
                        value: selected.contains(i),
                        onChanged:
                            (v) => refresh(() {
                              if (v == true) {
                                selected.add(i);
                              } else {
                                selected.remove(i);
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
                        label.trim().isEmpty
                            ? null
                            : () => Navigator.pop(
                              ctx,
                              card.update(
                                name: label.trim(),
                                bank: bank,
                                displayName: displayName.trim(),
                                section: section,
                                group:
                                    category.trim().isEmpty
                                        ? 'Other'
                                        : category.trim(),
                                shade: color,
                                lists: selected.toList(),
                              ),
                            ),
                    child: Text(duplicate == null ? 'Save' : 'Keep both'),
                  ),
                ],
              ),
        ),
  );
}

class Presentation extends StatefulWidget {
  final CardData item;
  const Presentation(this.item, {super.key});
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

  @override
  Widget build(BuildContext context) {
    final style = styleFor(widget.item);
    return Scaffold(
      backgroundColor: style.start,
      body: CustomPaint(
        painter: Backdrop(style),
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Close',
                  color: style.ink,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: DisplayPanel(widget.item),
                  ),
                ),
              ),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}
