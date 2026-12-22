import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../vault/vault.dart';

const inks = [
  Color(0xff075750),
  Color(0xff2144ac),
  Color(0xff841d4b),
  Color(0xff573499),
  Color(0xff914113),
  Color(0xff20314c),
];
Widget qrImage(CardData item, {double? size}) => Image.memory(
  item.code.png,
  width: size,
  height: size,
  fit: BoxFit.contain,
  filterQuality: FilterQuality.none,
  semanticLabel: 'QR for ${item.label}',
);

class WalletCard extends StatelessWidget {
  const WalletCard(this.card, this.onOpen, this.onStar, {super.key});
  final CardData card;
  final VoidCallback onOpen, onStar;
  @override
  Widget build(BuildContext context) {
    final tone = inks[card.color];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 5),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tone, Color.lerp(tone, Colors.black, .53)!],
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onOpen,
          child: Stack(
            children: [
              for (int i = 0; i < 9; i++)
                Positioned(
                  right: -160 + i * 10.0,
                  bottom: -160 + i * 7.0,
                  child: Container(
                    width: 360,
                    height: 360,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white12),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 12, 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.wallet_outlined, color: Colors.white),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            card.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              letterSpacing: 1,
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
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: qrImage(card),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            card.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const Icon(Icons.open_in_full, color: Colors.white70),
                      ],
                    ),
                  ],
                ),
              ),
            ],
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
                    Center(child: qrImage(card, size: 110)),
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
                    TextFormField(
                      initialValue: label,
                      maxLength: 40,
                      decoration: InputDecoration(
                        labelText: 'Label',
                        hintText:
                            section == Section.others
                                ? 'Name or nickname'
                                : null,
                      ),
                      onChanged: (s) => refresh(() => label = s),
                    ),
                    TextFormField(
                      initialValue: category,
                      maxLength: 24,
                      decoration: const InputDecoration(labelText: 'Category'),
                      onChanged: (s) => category = s,
                    ),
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              tooltip: 'Close',
              color: Colors.black,
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ),
          Expanded(
            child: Center(
              child: qrImage(
                widget.item,
                size: MediaQuery.sizeOf(context).shortestSide,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Text(
              widget.item.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 22, color: Colors.black),
            ),
          ),
        ],
      ),
    ),
  );
}
