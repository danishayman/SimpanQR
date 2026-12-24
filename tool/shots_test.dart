// Draws the store screenshots from the real app with made-up cards. Run:
// flutter test tool/shots_test.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:simpanqr/main.dart';
import 'package:simpanqr/scanner/scan.dart';
import 'package:simpanqr/vault/vault.dart';
import '../test/scan_test.dart' show sample;
import '../test/stack_test.dart' show work;

const shots = [
  ('play/phone', Size(360, 640), 3.0, TargetPlatform.android),
  ('apple/iphone-6.9', Size(440, 956), 3.0, TargetPlatform.iOS),
  ('apple/ipad-13', Size(1032, 1376), 2.0, TargetPlatform.iOS),
];

CardData card(String label, String name, int color, Section section) {
  final grid = sample('SimpanQR sample: $label');
  final decoded = decodeGrid(grid);
  return CardData(
    SymbolData(renderGrid(grid), decoded.$1, decoded.$2),
    label,
    '',
    color,
    displayName: name,
    section: section,
    favorite: color.isOdd,
  );
}

/// Tests draw text that names no font, such as button labels, as solid blocks.
/// Phones use the system font for it.
InlineSpan readable(InlineSpan span) =>
    span is! TextSpan
        ? span
        : TextSpan(
          text: span.text,
          style:
              span.style?.fontFamily == null
                  ? (span.style ?? const TextStyle()).copyWith(
                    fontFamily: 'Roboto',
                  )
                  : span.style,
          children: span.children?.map(readable).toList(),
        );

void main() {
  setUpAll(() async {
    final fonts = Directory(
      '${File(Platform.resolvedExecutable).parent.parent.parent.path}/material_fonts',
    );
    Future<void> load(String family, List<String> files) {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(
          Future.value(
            ByteData.sublistView(File('${fonts.path}/$f').readAsBytesSync()),
          ),
        );
      }
      return loader.load();
    }

    const roboto = [
      'roboto-regular.ttf',
      'roboto-medium.ttf',
      'roboto-bold.ttf',
      'roboto-black.ttf',
    ];
    for (final f in [
      'Roboto',
      'CupertinoSystemText',
      'CupertinoSystemDisplay',
    ]) {
      await load(f, roboto);
    }
    await load('MaterialIcons', ['materialicons-regular.otf']);
  });

  for (final (folder, size, ratio, platform) in shots) {
    testWidgets(folder, (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      debugDisableShadows = false;
      tester.view.devicePixelRatio = ratio;
      tester.view.physicalSize = size * ratio;
      // ignore: invalid_use_of_visible_for_testing_member
      FlutterSecureStorage.setMockInitialValues({
        'mended': 'yes',
        'welcomed': 'yes',
        'name': 'Aina',
        'theme': 'light',
      });
      final vault = Directory.systemTemp.createTempSync('simpanqr-shots-');
      final bus = tester.binding.defaultBinaryMessenger;
      bus.setMockMethodCallHandler(
        bridge,
        (call) async => call.method == 'directory' ? vault.path : null,
      );
      await tester.runAsync(
        () => Vault.save([
          card('My stall', 'Aina', 1, Section.mine),
          card('Personal', 'Aina', 2, Section.mine),
          card('Weekend market', 'Aina', 3, Section.mine),
          card('Savings', 'Aina', 0, Section.mine),
          card('Lunch', 'Kak Yah Kitchen', 4, Section.others),
          card('Badminton', 'Hafiz', 3, Section.others),
          card('Rent', 'Mei Ling', 1, Section.others),
        ]),
      );
      final root = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(key: root, child: const Wallet()),
      );
      await work(tester);

      var n = 0;
      Future<void> shoot(String name) async {
        for (final e in find.byType(RichText).evaluate()) {
          final text = e.renderObject! as RenderParagraph;
          text.text = readable(text.text);
        }
        await tester.pump();
        await tester.runAsync(() async {
          final box =
              root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final frame = await box.toImage(pixelRatio: ratio);
          final data = await frame.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          // The stores refuse images with transparency.
          final flat = img.Image.fromBytes(
            width: frame.width,
            height: frame.height,
            bytes: data!.buffer,
            numChannels: 4,
          ).convert(numChannels: 3);
          File('store/$folder/${++n}-$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(img.encodePng(flat));
        });
      }

      await shoot('cards');
      await tester.tap(find.bySemanticsLabel(RegExp('^QR for ')).first);
      await work(tester);
      await shoot('fullscreen');
      await tester.tap(find.byTooltip('Close'));
      await work(tester);
      await tester.tap(find.text('Others'));
      await work(tester);
      await shoot('others');
      await tester.tap(find.byTooltip('Search all cards'));
      await work(tester);
      await shoot('search');
      await tester.pageBack();
      await work(tester);
      await tester.tap(find.byTooltip('Wallet settings'));
      await work(tester);
      await shoot('settings');
      debugDefaultTargetPlatformOverride = null;
      debugDisableShadows = true;
      bus.setMockMethodCallHandler(bridge, null);
      tester.view.reset();
      vault.deleteSync(recursive: true);
    });
  }
}
