import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../vault/vault.dart';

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

enum Motif { rings, rays, tiles, waves, ribbons }

class BankStyle {
  final String name;
  final Color start, end, ink;
  final Motif motif;
  const BankStyle(
    this.name,
    this.start,
    this.end,
    this.motif, [
    this.ink = Colors.white,
  ]);
}

const navy = Color(0xff092d50);
const banks = [
  BankStyle(
    'Maybank',
    Color(0xffffdb54),
    Color(0xffffb000),
    Motif.rays,
    Color(0xff201703),
  ),
  BankStyle('CIMB', Color(0xffde1533), Color(0xff800322), Motif.ribbons),
  BankStyle('RHB', Color(0xff81d8fa), Color(0xffedf8ff), Motif.tiles, navy),
  BankStyle('Public Bank', Color(0xffcc1830), Color(0xff8a0a19), Motif.tiles),
  BankStyle(
    'Hong Leong Bank',
    Color(0xff124ca9),
    Color(0xff081c46),
    Motif.ribbons,
  ),
  BankStyle('Bank Islam', Color(0xffa31342), Color(0xff510f31), Motif.tiles),
  BankStyle('Bank Rakyat', Color(0xff0067b9), Color(0xff03295e), Motif.rays),
  BankStyle('BSN', Color(0xff087680), Color(0xff033e51), Motif.waves),
  BankStyle('AmBank', Color(0xffd63218), Color(0xff930628), Motif.rays),
  BankStyle('AFFIN', Color(0xff095aa7), Color(0xff001940), Motif.rings),
  BankStyle('Alliance Bank', Color(0xff003483), Color(0xff1f599a), Motif.tiles),
  BankStyle(
    'Bank Muamalat',
    Color(0xff164a6d),
    Color(0xff212747),
    Motif.ribbons,
  ),
  BankStyle('Agrobank', Color(0xffb31b2e), Color(0xff570918), Motif.waves),
  BankStyle('UOB', Color(0xff00295a), Color(0xff005dab), Motif.ribbons),
  BankStyle('OCBC', Color(0xffce0d24), Color(0xff7b071c), Motif.rings),
  BankStyle('HSBC', Color(0xff333841), Color(0xff111215), Motif.tiles),
  BankStyle(
    'Standard Chartered',
    Color(0xff005d95),
    Color(0xff00634e),
    Motif.waves,
  ),
  BankStyle('GXBank', Color(0xff7131d1), Color(0xff351080), Motif.rings),
  BankStyle('AEON Bank', Color(0xff87358c), Color(0xff490454), Motif.rays),
  BankStyle('Boost Bank', Color(0xff702154), Color(0xffb4113d), Motif.ribbons),
  BankStyle(
    'Setel',
    Color(0xff09baff),
    Color(0xff00a5f4),
    Motif.waves,
    Color(0xff00234c),
  ),
  BankStyle(
    "Touch 'n Go eWallet",
    Color(0xff0071ca),
    Color(0xff003780),
    Motif.rays,
  ),
  BankStyle('GrabPay', Color(0xff00834b), Color(0xff004b39), Motif.rings),
  BankStyle('Boost', Color(0xffd62545), Color(0xff940535), Motif.waves),
];
BankStyle styleFor(CardData card) {
  final color = inks[card.color];
  return banks.where((b) => b.name == card.bank).firstOrNull ??
      BankStyle('', color, Color.lerp(color, Colors.black, .52)!, Motif.rings);
}

class Backdrop extends CustomPainter {
  final BankStyle style;
  const Backdrop(this.style);
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final area = Offset.zero & size;
    canvas.save();
    canvas.clipRect(area);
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
    for (int i = 0; i < 14; i++) {
      final t = i / 14;
      switch (style.motif) {
        case Motif.rings:
          canvas.drawCircle(Offset(w * .96, h * .90), w * (.17 + t * .52), pen);
        case Motif.rays:
          canvas.drawLine(
            Offset(w * .08, h * .08),
            Offset(w * (.14 + t * 2), h * (1.6 - t * 1.58)),
            pen..strokeWidth = w * .009,
          );
        case Motif.tiles:
          final x = w * (.5 + t * .85);
          canvas.drawPath(
            Path()
              ..moveTo(x, 0)
              ..lineTo(x - w * .36, h * .48)
              ..lineTo(x, h),
            pen,
          );
        case Motif.waves:
          final y = h * (.64 + t * .44);
          canvas.drawPath(
            Path()
              ..moveTo(0, y)
              ..cubicTo(
                w * .30,
                y - h * .32,
                w * .68,
                y + h * .27,
                w,
                y - h * .25,
              ),
            pen,
          );
        case Motif.ribbons:
          canvas.drawLine(
            Offset(w * (t * 2 - .9), h),
            Offset(w * (t * 2 + .1), 0),
            pen..strokeWidth = w * (i % 3 == 0 ? .042 : .005),
          );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(Backdrop oldDelegate) => style != oldDelegate.style;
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
                      const BankStyle(
                        '',
                        Color(0xff506673),
                        Color(0xff192932),
                        Motif.rings,
                      ),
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
                          border: OutlineInputBorder(),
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
                                    leading: ClipRRect(
                                      borderRadius: BorderRadius.circular(9),
                                      child: CustomPaint(
                                        painter: Backdrop(b),
                                        size: const Size(54, 36),
                                      ),
                                    ),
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
    final hasName = card.displayName.isNotEmpty;
    final styled = style.name.isNotEmpty || hasName;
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
        Paint()..color = pink,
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
