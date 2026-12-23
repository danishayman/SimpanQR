import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

/// A stand for one provider: its field color, foot and logo.
class BankStyle {
  final String name;
  final Color start, end, ink;

  /// Null for cards without a bank, which use a gradient instead of a stand.
  final String? logo;
  const BankStyle(
    this.name,
    this.start,
    this.end, [
    this.logo,
    this.ink = Colors.white,
  ]);
  String get asset => 'assets/banks/$logo.png';
  Color get footInk =>
      end.computeLuminance() > .25 ? const Color(0xff17171c) : Colors.white;
}

const banks = [
  BankStyle(
    'Maybank',
    Color(0xffffc800),
    Color(0xff000000),
    'maybank',
    Color(0xff201703),
  ),
  // Wordmarks in a plain typeface, not the providers' own logos.
  BankStyle(
    'MAE',
    Color(0xffffd400),
    Color(0xff17171c),
    'mae',
    Color(0xff201703),
  ),
  BankStyle('ShopeePay', Color(0xffee4d2d), Color(0xff9c2410), 'shopeepay'),
  BankStyle('CIMB', Color(0xffb5121b), Color(0xff6d0710), 'cimb'),
  BankStyle(
    'RHB',
    Color(0xff5bc5ec),
    Color(0xff0a5ea8),
    'rhb',
    Color(0xff092d50),
  ),
  BankStyle('Public Bank', Color(0xffc8102e), Color(0xff7c0a1c), 'public_bank'),
  BankStyle(
    'Hong Leong Bank',
    Color(0xff0b3c8c),
    Color(0xffd0202e),
    'hong_leong_bank',
  ),
  BankStyle('Bank Islam', Color(0xffa31342), Color(0xff510f31), 'bank_islam'),
  BankStyle('Bank Rakyat', Color(0xff0071bd), Color(0xfff58220), 'bank_rakyat'),
  BankStyle('BSN', Color(0xff009cbc), Color(0xff033e51), 'bsn'),
  BankStyle('AmBank', Color(0xffd6202a), Color(0xffffd200), 'ambank'),
  BankStyle('AFFIN', Color(0xff095aa7), Color(0xff001940), 'affin'),
  BankStyle(
    'Alliance Bank',
    Color(0xff003483),
    Color(0xff001d4d),
    'alliance_bank',
  ),
  BankStyle(
    'Bank Muamalat',
    Color(0xffe8590c),
    Color(0xff003a72),
    'bank_muamalat',
  ),
  BankStyle('Agrobank', Color(0xffb31b2e), Color(0xff570918), 'agrobank'),
  BankStyle('UOB', Color(0xff00295a), Color(0xffd8232a), 'uob'),
  BankStyle('OCBC', Color(0xffce0d24), Color(0xff7b071c), 'ocbc'),
  BankStyle('HSBC', Color(0xff2b2f36), Color(0xffdb0011), 'hsbc'),
  BankStyle(
    'Standard Chartered',
    Color(0xff005d95),
    Color(0xff00634e),
    'standard_chartered',
  ),
  BankStyle('GXBank', Color(0xff7131d1), Color(0xff351080), 'gxbank'),
  BankStyle('AEON Bank', Color(0xff87358c), Color(0xff490454), 'aeon_bank'),
  BankStyle('Boost Bank', Color(0xff702154), Color(0xffb4113d), 'boost_bank'),
  BankStyle(
    'Setel',
    Color(0xff0bb4f5),
    Color(0xff00234c),
    'setel',
    Color(0xff00234c),
  ),
  BankStyle(
    "Touch 'n Go eWallet",
    Color(0xff005abb),
    Color(0xff003780),
    'touch_n_go',
  ),
  BankStyle('GrabPay', Color(0xff00834b), Color(0xff004b39), 'grabpay'),
  BankStyle('Boost', Color(0xffd62545), Color(0xff8a0a30), 'boost'),
];

/// Offered directly in the editor. The rest are one tap further, in the list.
const topBanks = [
  'Maybank',
  'MAE',
  'CIMB',
  'Public Bank',
  'RHB',
  'Hong Leong Bank',
  'Bank Islam',
  "Touch 'n Go eWallet",
  'GrabPay',
  'ShopeePay',
];

/// Other ways people write a provider. Its full name always matches.
const _aliases = {
  'Maybank': ['maybank2u', 'm2u'],
  'MAE': ['mae by maybank'],
  'ShopeePay': ['shopee pay', 'shopee', 'spay'],
  'Public Bank': ['publicbank', 'pbe', 'pbb'],
  'Hong Leong Bank': ['hong leong', 'hlb'],
  'Bank Islam': ['bankislam'],
  'Bank Rakyat': ['bankrakyat'],
  'BSN': ['bank simpanan nasional'],
  'AmBank': ['am bank'],
  'AFFIN': ['affinbank'],
  'Alliance Bank': ['alliance'],
  'Bank Muamalat': ['muamalat'],
  'Agrobank': ['agro bank'],
  'Standard Chartered': ['stanchart'],
  'GXBank': ['gx bank', 'gx'],
  'AEON Bank': ['aeon'],
  "Touch 'n Go eWallet": ['touch n go', 'touch and go', 'touchngo', 'tng'],
  'GrabPay': ['grab pay', 'grab'],
};

String _plain(String text) =>
    ' ${text.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), ' ').trim()} ';

/// The provider named in a label, as whole words. The first one mentioned
/// wins, then the longest, so "Boost Bank" is not mistaken for "Boost".
BankStyle? bankIn(String label) {
  final text = _plain(label);
  BankStyle? best;
  var at = text.length, length = 0;
  for (final bank in banks) {
    for (final name in [bank.name, ...?_aliases[bank.name]]) {
      // Mae is also a person's name.
      if (name == 'MAE' && !RegExp(r'\bMAE\b').hasMatch(label)) continue;
      final word = _plain(name);
      final i = text.indexOf(word);
      if (i < 0 || i > at || (i == at && word.length <= length)) continue;
      best = bank;
      at = i;
      length = word.length;
    }
  }
  return best;
}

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
    if (style.logo != null) {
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
                                      b.name.isEmpty ? 'Others' : b.name,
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

// Paint the export separately so private labels and controls never
// reach the share sheet. Keep the QR at its original integral pixel pitch.
Future<Uint8List> shareImage(CardData card) async {
  final codec = await ui.instantiateImageCodec(card.code.png);
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  try {
    final style = styleFor(card);
    if (style.logo != null) return await _shareStand(card, style, image);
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

Future<ui.Image> _loadLogo(BankStyle style) async {
  final data = await rootBundle.load(style.asset);
  final codec = await ui.instantiateImageCodec(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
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
  final logo = await _loadLogo(style);
  final fitted = applyBoxFit(
    BoxFit.contain,
    Size(logo.width.toDouble(), logo.height.toDouble()),
    Size(width - 96, markHeight),
  );
  canvas.drawImageRect(
    logo,
    Offset.zero & fitted.source,
    Alignment.center.inscribe(
      fitted.destination,
      Rect.fromLTWH(48, 36, width - 96, markHeight),
    ),
    Paint()..filterQuality = FilterQuality.medium,
  );
  logo.dispose();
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
