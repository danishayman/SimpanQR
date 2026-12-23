import 'package:flutter/material.dart';
import 'banks.dart';

/// The provider's logo, prepared to sit directly on its card color.
class BankMark extends StatelessWidget {
  const BankMark(
    this.style, {
    super.key,
    this.height = 30,
    this.width,
    this.alignment = Alignment.center,
  });
  final BankStyle style;
  final double height;
  final double? width;
  final Alignment alignment;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: Image.asset(
      style.asset,
      fit: BoxFit.contain,
      alignment: alignment,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      semanticLabel: style.name,
    ),
  );
}

/// The small card face used in lists.
class BankChip extends StatelessWidget {
  const BankChip(this.style, {super.key});
  final BankStyle style;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: CustomPaint(
        painter: Backdrop(style),
        child: SizedBox(
          width: 72,
          height: 44,
          child:
              style.logo == null
                  ? null
                  : Center(child: BankMark(style, width: 60, height: 18)),
        ),
      ),
    ),
  );
}

/// The most used providers, as small card faces to tap.
class BankPicker extends StatelessWidget {
  const BankPicker(
    this.current,
    this.select, {
    super.key,
    this.more = const [],
  });
  final String current;

  /// Receives a provider's name, or an empty string to clear the choice.
  final ValueChanged<String> select;

  /// Other choices, placed after the providers.
  final List<Widget> more;
  @override
  Widget build(BuildContext context) => GridView(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    padding: EdgeInsets.zero,
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 100,
      mainAxisExtent: 56,
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
    ),
    children: [
      for (final name in topBanks)
        tile(context, banks.firstWhere((b) => b.name == name)),
      ...more,
    ],
  );

  Widget tile(BuildContext context, BankStyle style) {
    final chosen = style.name == current;
    return Semantics(
      button: true,
      selected: chosen,
      label: style.name,
      excludeSemantics: true,
      onTap: () => select(chosen ? '' : style.name),
      child: Tooltip(
        message: style.name,
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              width: 2.5,
              color:
                  chosen
                      ? Theme.of(context).colorScheme.primary
                      : Colors.transparent,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: CustomPaint(
              painter: Backdrop(style),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => select(chosen ? '' : style.name),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 11,
                    ),
                    child: BankMark(style),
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
