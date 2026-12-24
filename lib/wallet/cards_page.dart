import 'package:flutter/material.dart';
import '../vault/vault.dart';
import 'banks.dart';
import 'marks.dart';
import 'theme.dart';

/// Search, filter and sort the cards of every section. Pops with the chosen card.
class CardsPage extends StatefulWidget {
  const CardsPage({
    super.key,
    required this.sections,
    required this.cards,
    required this.sort,
    required this.stars,
    required this.onFilter,
    required this.onStar,
  });
  final List<Section> sections;
  final List<CardData> Function() cards;
  final String sort;
  final bool stars;
  final void Function(String sort, bool stars) onFilter;
  final Future<void> Function(CardData) onStar;
  @override
  State<CardsPage> createState() => _CardsPageState();
}

/// The filter shared by the stack and this page.
List<CardData> arrange(
  List<CardData> cards, {
  String query = '',
  String sort = 'Custom',
  bool stars = false,
}) {
  final items =
      cards
          .where(
            (c) =>
                (!stars || c.favorite) &&
                '${c.label} ${c.bank} ${c.displayName}'.toLowerCase().contains(
                  query.trim().toLowerCase(),
                ),
          )
          .toList();
  if (sort == 'Name')
    items.sort(
      (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
  if (sort == 'Newest') items.sort((a, b) => b.created.compareTo(a.created));
  return items;
}

class _CardsPageState extends State<CardsPage> {
  late var sort = widget.sort, stars = widget.stars;
  String query = '';

  /// The only section shown, or null for all of them.
  Section? section;

  void change(VoidCallback edit) {
    setState(edit);
    widget.onFilter(sort, stars);
  }

  @override
  Widget build(BuildContext context) {
    final items = arrange(
      [
        for (final s in widget.sections)
          if (section == null || s == section)
            ...widget.cards().where((c) => c.section == s),
      ],
      query: query,
      sort: sort,
      stars: stars,
    );
    final scheme = Theme.of(context).colorScheme;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final step = 78 * scale.clamp(1.0, 2.5);
    return Scaffold(
      appBar: AppBar(title: const Text('All cards')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText:
                          section == null
                              ? stars
                                  ? 'Search favorites'
                                  : 'Search all codes'
                              : 'Search ${section!.title}',
                      filled: true,
                      fillColor: scheme.surfaceContainerHighest,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: scheme.primary, width: 2),
                      ),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: PopupMenuButton<String>(
                        tooltip: 'Sort',
                        icon: const Icon(Icons.sort),
                        onSelected: (v) => change(() => sort = v),
                        itemBuilder:
                            (_) => [
                              for (final s in ['Custom', 'Name', 'Newest'])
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
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      choice('All', null, false),
                      choice('Favorites', null, true),
                      for (final s in widget.sections)
                        choice(s.title, s, false),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child:
                      items.isEmpty
                          ? const Center(
                            child: Text(
                              'No matching codes',
                              style: TextStyle(fontSize: 17),
                            ),
                          )
                          : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 56),
                            itemExtent: step,
                            itemCount: items.length,
                            itemBuilder: (_, i) => strip(items[i], step),
                          ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget choice(String title, Section? only, bool favorites) {
    final selected = section == only && stars == favorites;
    return Reveal(
      selected,
      Pill(
        title,
        selected,
        () => change(() {
          section = only;
          stars = favorites;
        }),
      ),
    );
  }

  // Each strip hangs below its row, where the next card covers it.
  Widget strip(CardData c, double step) {
    final style = styleFor(c);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: step + 26,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40141028),
                  blurRadius: 14,
                  offset: Offset(0, -3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: CustomPaint(
                painter: Backdrop(style),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: () => Navigator.pop(context, c),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 8, 26),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: style.ink,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (c.displayName.isNotEmpty)
                                  Text(
                                    c.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: style.ink,
                                      fontSize: 14,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (style.logo != null)
                            BankMark(
                              style,
                              width: 104,
                              height: 28,
                              alignment: Alignment.centerRight,
                            ),
                          IconButton(
                            tooltip: c.favorite ? 'Unfavorite' : 'Favorite',
                            color: style.ink,
                            onPressed: () async {
                              await widget.onStar(c);
                              if (mounted) setState(() {});
                            },
                            icon: Icon(
                              c.favorite
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
