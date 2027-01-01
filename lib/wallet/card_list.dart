import 'dart:math';
import 'package:flutter/material.dart';
import '../vault/vault.dart';
import 'banks.dart';
import 'marks.dart';
import 'theme.dart';

/// The cards of one category as rows to scroll. A tap opens the code.
class CardList extends StatefulWidget {
  const CardList(
    this.items, {
    super.key,
    required this.current,
    required this.onOpen,
    required this.onAction,
  });
  final List<CardData> items;

  /// The card in use, which is scrolled into view when it was just added.
  final String? current;
  final ValueChanged<CardData> onOpen;

  /// Runs one of [actions] on a card.
  final void Function(CardData card, String action) onAction;
  static const actions = ['Edit', 'Share', 'Favorite'];
  @override
  State<CardList> createState() => _CardListState();
}

class _CardListState extends State<CardList> {
  final scroll = ScrollController();
  static const edge = 4.0;
  double extent = 68;

  @override
  void didUpdateWidget(CardList old) {
    super.didUpdateWidget(old);
    final at = widget.items.indexWhere((c) => c.id == widget.current);
    if (at < 0 || old.items.any((c) => c.id == widget.current)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scroll.hasClients) return;
      // The position may not know about the new row yet.
      final end =
          widget.items.length * extent +
          2 * edge -
          scroll.position.viewportDimension;
      final to = min(at * extent, max(0.0, end));
      if (calm(context)) {
        scroll.jumpTo(to);
      } else {
        scroll.animateTo(
          to,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    extent = 68 * scale.clamp(1.0, 2.5);
    return ListView.builder(
      controller: scroll,
      padding: const EdgeInsets.symmetric(vertical: edge),
      itemExtent: extent,
      itemCount: widget.items.length,
      itemBuilder: (_, i) => row(widget.items[i]),
    );
  }

  Widget row(CardData c) {
    final scheme = Theme.of(context).colorScheme;
    final style = styleFor(c);
    // A card without notes is labeled with its bank or its name.
    final second =
        c.displayName.isNotEmpty && c.displayName != c.label
            ? c.displayName
            : c.bank != c.label
            ? c.bank
            : '';
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => widget.onOpen(c),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
          child: Row(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  BankChip(style),
                  if (style.logo == null)
                    Icon(Icons.qr_code_2, color: style.ink, size: 26),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (second.isNotEmpty)
                      Text(
                        second,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          color: scheme.onSurface.withValues(alpha: .72),
                        ),
                      ),
                  ],
                ),
              ),
              if (c.favorite)
                const Icon(
                  Icons.star_rounded,
                  size: 20,
                  semanticLabel: 'In favorites',
                ),
              PopupMenuButton<String>(
                tooltip: 'Options for ${c.label}',
                icon: const Icon(Icons.more_vert),
                onSelected: (action) => widget.onAction(c, action),
                itemBuilder:
                    (_) => [
                      for (final action in CardList.actions)
                        PopupMenuItem(
                          value: action,
                          child: Text(
                            action == 'Favorite' && c.favorite
                                ? 'Unfavorite'
                                : action,
                          ),
                        ),
                    ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
