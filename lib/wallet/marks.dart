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
