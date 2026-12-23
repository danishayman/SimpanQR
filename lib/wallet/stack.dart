import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../vault/vault.dart';
import 'design.dart';
import 'theme.dart';

/// Swipe left to throw the top card aside, right to bring it back.
class CardStack extends StatefulWidget {
  const CardStack(
    this.items,
    this.current,
    this.changed,
    this.open,
    this.star, {
    super.key,
  });
  final List<CardData> items;
  final String current;
  final ValueChanged<String> changed;
  final ValueChanged<CardData> open, star;
  @override
  State<CardStack> createState() => _CardStackState();
}

class _CardStackState extends State<CardStack>
    with SingleTickerProviderStateMixin {
  late int target = find();
  late final place = AnimationController.unbounded(
    vsync: this,
    value: target.toDouble(),
  );
  double drag = 0;

  int find() => max(0, widget.items.indexWhere((c) => c.id == widget.current));

  @override
  void didUpdateWidget(CardStack old) {
    super.didUpdateWidget(old);
    final next = find();
    if (!listEquals(
      old.items.map((c) => c.id).toList(),
      widget.items.map((c) => c.id).toList(),
    )) {
      target = next;
      place.value = next.toDouble();
    } else if (next != target) {
      glide(next);
    }
  }

  @override
  void dispose() {
    place.dispose();
    super.dispose();
  }

  void glide(int next) {
    target = next;
    if (calm(context)) {
      place.value = next.toDouble();
    } else {
      place.animateTo(
        next.toDouble(),
        duration: const Duration(milliseconds: 420),
        curve: const Cubic(.2, .9, .25, 1),
      );
    }
  }

  void settle(int next) {
    next = next.clamp(0, widget.items.length - 1);
    final moved = next != target;
    glide(next);
    if (moved) {
      HapticFeedback.selectionClick();
      widget.changed(widget.items[next].id);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(18) / 18;
      final peek = 44 * scale.clamp(1.0, 1.4);
      final room = peek * min(2, widget.items.length - 1);
      final width = min(box.maxWidth - 40, 420.0);
      final height = min(box.maxHeight - room - 8, width * 1.46);
      final top = (box.maxHeight - room - height) / 2 + room;
      final last = widget.items.length - 1;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) {
          place.stop();
          drag = place.value;
        },
        onHorizontalDragUpdate: (d) {
          drag -= d.primaryDelta! / (width * .86);
          // Resist beyond either end.
          place.value =
              drag < 0
                  ? drag * .3
                  : drag > last
                  ? last + (drag - last) * .3
                  : drag;
        },
        onHorizontalDragCancel: () => glide(target),
        onHorizontalDragEnd: (d) {
          final speed = d.primaryVelocity ?? 0;
          final shift = place.value - target;
          settle(
            speed.abs() > 450
                ? target + (speed < 0 ? 1 : -1)
                : shift.abs() > .28
                ? place.value.round() == target
                    ? target + shift.sign.toInt()
                    : place.value.round()
                : target,
          );
        },
        child: AnimatedBuilder(
          animation: place,
          builder: (context, _) {
            final at = place.value;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (
                  var i = min(last, at.floor() + 3);
                  i >= max(0, at.floor() - 1);
                  i--
                )
                  Positioned(
                    key: ValueKey(widget.items[i].id),
                    left: (box.maxWidth - width) / 2,
                    top: top,
                    width: width,
                    height: height,
                    child: pose(
                      i,
                      i - at,
                      (box.maxWidth + width) / 2 + height * .12,
                      peek,
                    ),
                  ),
              ],
            );
          },
        ),
      );
    },
  );

  Widget pose(int i, double p, double travel, double peek) {
    final item = widget.items[i];
    final front = i == target;
    final behind = min(max(p, 0.0), 3.0);
    final transform =
        p <= 0
            ? (Matrix4.translationValues(p * travel, p * -18, 0)
              ..rotateZ(p * pi / 30))
            : (Matrix4.translationValues(0, -behind * peek, 0)..multiply(
              Matrix4.diagonal3Values(1 - behind * .055, 1 - behind * .055, 1),
            ));
    return Opacity(
      opacity:
          p < 0
              ? ((1 + p) / .3).clamp(0.0, 1.0)
              : (1 - (behind - 2) / .6).clamp(0.0, 1.0),
      child: Transform(
        transform: transform,
        alignment: Alignment.topCenter,
        child: ExcludeSemantics(
          excluding: !front,
          child: GestureDetector(
            onTap: front ? null : () => settle(i),
            child: AbsorbPointer(
              absorbing: !front,
              child: ExcludeFocus(
                excluding: !front,
                child: RepaintBoundary(
                  child: WalletCard(
                    item,
                    () => widget.open(item),
                    () => widget.star(item),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
