import 'package:flutter/material.dart';
import '../vault/vault.dart';
import 'banks.dart';
import 'marks.dart';
import 'theme.dart';

/// Search, filter and sort one section. Pops with the chosen card's id.
class CardsPage extends StatefulWidget {
  const CardsPage({
    super.key,
    required this.section,
    required this.cards,
    required this.sort,
    required this.stars,
    required this.category,
    required this.onFilter,
    required this.onStar,
  });
  final Section section;
  final List<CardData> Function() cards;
  final String sort, category;
  final bool stars;
  final void Function(String sort, bool stars, String category) onFilter;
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
  String category = 'All',
}) {
  final items =
      cards
          .where(
            (c) =>
                (!stars || c.favorite) &&
                (category == 'All' || category == c.category) &&
                '${c.label} ${c.category} ${c.bank} ${c.displayName}'
                    .toLowerCase()
                    .contains(query.trim().toLowerCase()),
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
  late var sort = widget.sort, category = widget.category, stars = widget.stars;
  String query = '';

  void change(VoidCallback edit) {
    setState(edit);
    widget.onFilter(sort, stars, category);
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.cards();
    final items = arrange(
      all,
      query: query,
      sort: sort,
      stars: stars,
      category: category,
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
                          widget.section == Section.mine
                              ? 'Search my codes'
                              : 'Search people',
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
                      Pill(
                        'All',
                        !stars && category == 'All',
                        () => change(() {
                          stars = false;
                          category = 'All';
                        }),
                      ),
                      Pill(
                        'Favorites',
                        stars,
                        () => change(() => stars = !stars),
                      ),
                      for (final s in {...all.map((c) => c.category)})
                        if (s != 'All')
                          Pill(
                            s,
                            s == category,
                            () => change(
                              () => category = s == category ? 'All' : s,
                            ),
                          ),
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
                    onTap: () => Navigator.pop(context, c.id),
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
                                Text(
                                  c.category,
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
