import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../vault/vault.dart';
import 'marks.dart';

const inks = [
  Color(0xff075750),
  Color(0xff2144ac),
  Color(0xff841d4b),
  Color(0xff573499),
  Color(0xff914113),
  Color(0xff20314c),
];
const pink = Color(0xffd60062);
// The stored modules are black and white. Lighten leaves white pixels white.
const tint = ColorFilter.mode(pink, BlendMode.lighten);

/// A stand for one provider: its field color, foot, lettering and symbol.
class BankStyle {
  final String name;
  final Color start, end, ink;

  /// Null for custom colors, which use a gradient instead of a stand.
  final Mark? mark;
  const BankStyle(
    this.name,
    this.start,
    this.end, [
    this.mark,
    this.ink = Colors.white,
  ]);
  Color get footInk =>
      end.computeLuminance() > .25 ? const Color(0xff17171c) : Colors.white;
}

const banks = [
  BankStyle(
    'Maybank',
    Color(0xffffc800),
    Color(0xff000000),
    Mark(
      'Maybank',
      Shape.disc,
      ink: Color(0xff000000),
      accent: Color(0xff000000),
      weight: FontWeight.w900,
    ),
    Color(0xff201703),
  ),
  BankStyle(
    'CIMB',
    Color(0xffb5121b),
    Color(0xff6d0710),
    Mark(
      'CIMB',
      Shape.arrow,
      ink: Color(0xffffffff),
      accent: Color(0xffffffff),
      weight: FontWeight.w900,
      after: true,
      spacing: 0,
    ),
  ),
  BankStyle(
    'RHB',
    Color(0xff5bc5ec),
    Color(0xff0a5ea8),
    Mark(
      'RHB',
      Shape.diamond,
      ink: Color(0xff0a5ea8),
      accent: Color(0xffee2e34),
      weight: FontWeight.w900,
      italic: true,
      after: true,
    ),
    Color(0xff092d50),
  ),
  BankStyle(
    'Public Bank',
    Color(0xffc8102e),
    Color(0xff7c0a1c),
    Mark(
      'PUBLIC BANK',
      Shape.hexagon,
      ink: Color(0xffffffff),
      accent: Color(0xffffffff),
      weight: FontWeight.w700,
      spacing: 1,
    ),
  ),
  BankStyle(
    'Hong Leong Bank',
    Color(0xff0b3c8c),
    Color(0xffd0202e),
    Mark(
      'HongLeong Bank',
      Shape.ring,
      ink: Color(0xffffffff),
      accent: Color(0xffff6b6b),
      weight: FontWeight.w700,
    ),
  ),
  BankStyle(
    'Bank Islam',
    Color(0xffa31342),
    Color(0xff510f31),
    Mark(
      'BANK ISLAM',
      Shape.crescent,
      ink: Color(0xffffffff),
      accent: Color(0xffffc9d6),
      weight: FontWeight.w700,
      spacing: 1,
    ),
  ),
  BankStyle(
    'Bank Rakyat',
    Color(0xff005baa),
    Color(0xfff58220),
    Mark(
      'BANK RAKYAT',
      Shape.burst,
      ink: Color(0xffffffff),
      accent: Color(0xffff9a3d),
      weight: FontWeight.w800,
      spacing: 0,
    ),
  ),
  BankStyle(
    'BSN',
    Color(0xff087680),
    Color(0xff033e51),
    Mark(
      'BSN',
      Shape.wave,
      ink: Color(0xffffffff),
      accent: Color(0xff7fe3e0),
      weight: FontWeight.w900,
      italic: true,
      spacing: 2,
    ),
  ),
  BankStyle(
    'AmBank',
    Color(0xffd6202a),
    Color(0xffffd200),
    Mark(
      'AmBank',
      Shape.arch,
      ink: Color(0xffffffff),
      accent: Color(0xffffd200),
      weight: FontWeight.w800,
      after: true,
    ),
  ),
  BankStyle(
    'AFFIN',
    Color(0xff095aa7),
    Color(0xff001940),
    Mark(
      'AFFIN',
      Shape.peak,
      ink: Color(0xffffffff),
      accent: Color(0xff6fc3ff),
      weight: FontWeight.w800,
      spacing: 5,
    ),
  ),
  BankStyle(
    'Alliance Bank',
    Color(0xff003483),
    Color(0xff001d4d),
    Mark(
      'ALLIANCE BANK',
      Shape.chevron,
      ink: Color(0xffffffff),
      accent: Color(0xff62b5ff),
      weight: FontWeight.w700,
      spacing: 1,
    ),
  ),
  BankStyle(
    'Bank Muamalat',
    Color(0xff212747),
    Color(0xffe07a1f),
    Mark(
      'Bank Muamalat',
      Shape.knot,
      ink: Color(0xffffffff),
      accent: Color(0xfff59a45),
      weight: FontWeight.w600,
    ),
  ),
  BankStyle(
    'Agrobank',
    Color(0xffb31b2e),
    Color(0xff570918),
    Mark(
      'agrobank',
      Shape.leaf,
      ink: Color(0xffffffff),
      accent: Color(0xff9fd36a),
      weight: FontWeight.w800,
    ),
  ),
  BankStyle(
    'UOB',
    Color(0xff00295a),
    Color(0xffd8232a),
    Mark(
      'UOB',
      Shape.bars,
      ink: Color(0xffffffff),
      accent: Color(0xfff0484e),
      weight: FontWeight.w900,
      spacing: 1,
    ),
  ),
  BankStyle(
    'OCBC',
    Color(0xffce0d24),
    Color(0xff7b071c),
    Mark(
      'OCBC Bank',
      Shape.sail,
      ink: Color(0xffffffff),
      accent: Color(0xffffffff),
      weight: FontWeight.w800,
    ),
  ),
  BankStyle(
    'HSBC',
    Color(0xff2b2f36),
    Color(0xffdb0011),
    Mark(
      'HSBC',
      Shape.bowtie,
      ink: Color(0xffffffff),
      accent: Color(0xfff0303c),
      weight: FontWeight.w700,
      after: true,
      spacing: 2,
    ),
  ),
  BankStyle(
    'Standard Chartered',
    Color(0xff005d95),
    Color(0xff00634e),
    Mark(
      'standard chartered',
      Shape.loops,
      ink: Color(0xffffffff),
      accent: Color(0xff5fe08a),
      weight: FontWeight.w600,
    ),
  ),
  BankStyle(
    'GXBank',
    Color(0xff7131d1),
    Color(0xff351080),
    Mark(
      'GXBank',
      Shape.spark,
      ink: Color(0xffffffff),
      accent: Color(0xffd9b8ff),
      weight: FontWeight.w900,
      after: true,
    ),
  ),
  BankStyle(
    'AEON Bank',
    Color(0xff87358c),
    Color(0xff490454),
    Mark(
      'AEON BANK',
      Shape.oval,
      ink: Color(0xffffffff),
      accent: Color(0xffffb3f4),
      weight: FontWeight.w800,
      spacing: 2,
    ),
  ),
  BankStyle(
    'Boost Bank',
    Color(0xff702154),
    Color(0xffb4113d),
    Mark(
      'boost bank',
      Shape.swoosh,
      ink: Color(0xffffffff),
      accent: Color(0xffff8aa5),
      weight: FontWeight.w900,
    ),
  ),
  BankStyle(
    'Setel',
    Color(0xff0bb4f5),
    Color(0xff00234c),
    Mark(
      'setel',
      Shape.drop,
      ink: Color(0xff00234c),
      accent: Color(0xffffffff),
      weight: FontWeight.w900,
      after: true,
    ),
    Color(0xff00234c),
  ),
  BankStyle(
    "Touch 'n Go eWallet",
    Color(0xff005abb),
    Color(0xff003780),
    Mark(
      "Touch 'n Go eWallet",
      Shape.arcs,
      ink: Color(0xffffffff),
      accent: Color(0xffffe14d),
      weight: FontWeight.w800,
      italic: true,
      after: true,
    ),
  ),
  BankStyle(
    'GrabPay',
    Color(0xff00834b),
    Color(0xff004b39),
    Mark(
      'GrabPay',
      Shape.lanes,
      ink: Color(0xffffffff),
      accent: Color(0xffa6f0c0),
      weight: FontWeight.w800,
    ),
  ),
  BankStyle(
    'Boost',
    Color(0xffd62545),
    Color(0xff8a0a30),
    Mark(
      'boost',
      Shape.bolt,
      ink: Color(0xffffffff),
      accent: Color(0xffffd1da),
      weight: FontWeight.w900,
    ),
  ),
];

BankStyle styleFor(CardData card) {
  final color = inks[card.color];
  return banks.where((b) => b.name == card.bank).firstOrNull ??
      BankStyle('', color, Color.lerp(color, Colors.black, .52)!);
}

/// Whether this really is a DuitNow code: EMV merchant data with its identifier.
bool isDuitNow(CardData card) =>
    card.code.text.startsWith('000201') &&
    card.code.text.contains('A0000006150001');

class Backdrop extends CustomPainter {
  final BankStyle style;

  /// Height of the colored foot of a bank's stand.
  final double foot;
  const Backdrop(this.style, {this.foot = 0});
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final area = Offset.zero & size;
    canvas.save();
    canvas.clipRect(area);
    if (style.mark != null) {
      canvas.drawRect(area, Paint()..color = style.start);
      if (foot > 0)
        canvas.drawRect(
          Rect.fromLTWH(0, h - foot, w, foot),
          Paint()..color = style.end,
        );
    } else {
      canvas.drawRect(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [style.start, style.end],
          ).createShader(area),
      );
      final pen =
          Paint()
            ..color = style.ink.withValues(alpha: .10)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * .003;
      for (var i = 0; i < 14; i++) {
        canvas.drawCircle(
          Offset(w * .96, h * .90),
          w * (.17 + i / 14 * .52),
          pen,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(Backdrop old) => style != old.style || foot != old.foot;
}

Future<String?> chooseBank(BuildContext context, String current) {
  var search = '';
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder:
        (ctx) => StatefulBuilder(
          builder: (ctx, refresh) {
            final options =
                [
                      const BankStyle('', Color(0xff506673), Color(0xff192932)),
                      ...banks,
                    ]
                    .where(
                      (b) => b.name.toLowerCase().contains(
                        search.trim().toLowerCase(),
                      ),
                    )
                    .toList();
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: FractionallySizedBox(
                heightFactor: .86,
                child: Column(
                  children: [
                    Text(
                      'Bank or e-wallet',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: TextField(
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Search providers',
                        ),
                        onChanged: (s) => refresh(() => search = s),
                      ),
                    ),
                    Expanded(
                      child:
                          options.isEmpty
                              ? const Center(
                                child: Text('No matching providers'),
                              )
                              : ListView.builder(
                                itemCount: options.length,
                                itemBuilder: (_, i) {
                                  final b = options[i];
                                  return ListTile(
                                    leading: BankChip(b),
                                    title: Text(
                                      b.name.isEmpty ? 'Custom color' : b.name,
                                    ),
                                    selected: b.name == current,
                                    trailing:
                                        b.name == current
                                            ? const Icon(Icons.check_circle)
                                            : null,
                                    onTap: () => Navigator.pop(ctx, b.name),
                                  );
                                },
                              ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
  );
}

// Paint the export separately so private labels, categories and controls never
// reach the share sheet. Keep the QR at its original integral pixel pitch.
Future<Uint8List> shareImage(CardData card) async {
  final codec = await ui.instantiateImageCodec(card.code.png);
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  try {
    final style = styleFor(card);
    if (style.mark != null) return await _shareStand(card, style, image);
    final hasName = card.displayName.isNotEmpty;
    final styled = hasName;
    final side = image.width.toDouble();
    final width = styled ? side + 120 : side;
    TextPainter typeset(String text, double fontSize) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: style.ink,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            height: 1.16,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      );
      painter.layout(maxWidth: width - 64);
      return painter;
    }

    final title = style.name.isEmpty ? null : typeset(style.name, width * .070);
    final name = hasName ? typeset(card.displayName, width * .048) : null;
    final top =
        styled
            ? (title == null ? 60.0 : (title.height + 84).ceilToDouble())
            : 0.0;
    final height =
        styled
            ? (top + side + (name == null ? 60 : name.height + 86))
                .ceilToDouble()
            : side;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    if (styled) Backdrop(style).paint(canvas, Size(width, height));
    void center(TextPainter? p, double y) {
      if (p == null) return;
      p.paint(canvas, Offset((width - p.width) / 2, y));
      p.dispose();
    }

    center(title, 38);
    final origin = Offset((width - side) / 2, top);
    if (styled)
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (origin & Size.square(side)).inflate(14),
          const Radius.circular(14),
        ),
        Paint()..color = Colors.white,
      );
    canvas.drawImage(
      image,
      origin,
      Paint()
        ..colorFilter = tint
        ..filterQuality = FilterQuality.none,
    );
    center(name, top + side + 39);
    final picture = recorder.endRecording();
    final output = await picture.toImage(width.toInt(), height.toInt());
    picture.dispose();
    try {
      final data = await output.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      output.dispose();
    }
  } finally {
    image.dispose();
  }
}

Future<Uint8List> _shareStand(
  CardData card,
  BankStyle style,
  ui.Image image,
) async {
  final side = image.width.toDouble();
  final width = side + 120;
  final national = isDuitNow(card);
  TextPainter line(List<TextSpan> spans, double size, Color color) =>
      TextPainter(
        text: TextSpan(
          children: spans,
          style: TextStyle(
            fontFamily: 'Roboto',
            color: color,
            fontSize: size,
            fontWeight: FontWeight.w800,
            height: 1.16,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: side);
  const night = Color(0xff17171c);
  final title = national ? line(duitNowLabel, side * .055, night) : null;
  final name =
      card.displayName.isEmpty
          ? null
          : line([TextSpan(text: card.displayName)], side * .055, night);
  final band =
      national
          ? line(
            const [TextSpan(text: 'MALAYSIA NATIONAL QR')],
            side * .055,
            Colors.white,
          )
          : null;
  final markHeight = width * .12;
  final frameTop = 36 + markHeight + 32;
  final qrTop =
      (frameTop + 14 + (title == null ? 0 : title.height + 16)).ceilToDouble();
  final panelBottom = qrTop + side + (name == null ? 0 : name.height + 20);
  final frameBottom = panelBottom + (band == null ? 14 : band.height + 32);
  final foot = width * .09;
  final height = (frameBottom + 28 + foot).ceilToDouble();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  Backdrop(style, foot: foot).paint(canvas, Size(width, height));
  paintMark(canvas, Rect.fromLTWH(48, 36, width - 96, markHeight), style.mark!);
  canvas.drawRRect(
    RRect.fromLTRBR(
      30,
      frameTop,
      width - 30,
      frameBottom,
      const Radius.circular(14),
    ),
    Paint()..color = pink,
  );
  canvas.drawRRect(
    RRect.fromLTRBR(
      44,
      frameTop + 14,
      width - 44,
      panelBottom,
      const Radius.circular(10),
    ),
    Paint()..color = Colors.white,
  );
  void center(TextPainter? p, double y) {
    if (p == null) return;
    p.paint(canvas, Offset((width - p.width) / 2, y));
    p.dispose();
  }

  center(title, frameTop + 30);
  canvas.drawImage(
    image,
    Offset(60, qrTop),
    Paint()
      ..colorFilter = tint
      ..filterQuality = FilterQuality.none,
  );
  center(name, qrTop + side);
  center(band, panelBottom + 16);
  final picture = recorder.endRecording();
  final output = await picture.toImage(width.toInt(), height.toInt());
  picture.dispose();
  try {
    final data = await output.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    output.dispose();
  }
}

const duitNowLabel = [
  TextSpan(text: 'Duit'),
  TextSpan(text: 'Now', style: TextStyle(color: pink)),
  TextSpan(text: ' QR', style: TextStyle(fontWeight: FontWeight.w500)),
];
