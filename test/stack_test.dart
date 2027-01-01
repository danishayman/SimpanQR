import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/main.dart';
import 'package:simpanqr/scanner/scan.dart';
import 'package:simpanqr/vault/vault.dart';
import 'package:simpanqr/wallet/banks.dart';
import 'package:simpanqr/wallet/design.dart';
import 'package:simpanqr/wallet/stack.dart';
import 'scan_test.dart' show sample;

const national =
    '00020101021126330014A000000615000101065012345204000053034585802MY';

CardData entry(
  String label, {
  String text = 'fixture',
  String bank = '',
  String name = '',
  Section section = Section.mine,
}) {
  final grid = sample(text);
  final decoded = decodeGrid(grid);
  return CardData(
    SymbolData(renderGrid(grid), decoded.$1, decoded.$2),
    label,
    '',
    0,
    bank: bank,
    displayName: name,
    section: section,
  );
}

/// Opens the real app over a real encrypted vault in a temporary folder.
Future<void> launch(WidgetTester tester, List<CardData> cards) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  FlutterSecureStorage.setMockInitialValues({
    'mended': 'yes',
    'welcomed': 'yes',
  });
  final folder = Directory.systemTemp.createTempSync('simpanqr-test-');
  final bus = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  bus.setMockMethodCallHandler(
    bridge,
    (call) async => call.method == 'directory' ? folder.path : null,
  );
  addTearDown(() {
    bus.setMockMethodCallHandler(bridge, null);
    tester.binding.setSurfaceSize(null);
    folder.deleteSync(recursive: true);
  });
  await tester.runAsync(() => Vault.save(cards));
  await tester.pumpWidget(const Wallet());
  await work(tester);
}

/// Lets real file and encryption work finish.
Future<void> work(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('swipe both ways, stop at the ends and use the arrows', (
    tester,
  ) async {
    await launch(tester, [entry('One'), entry('Two'), entry('Three')]);
    final deck = find.byType(CardStack);
    expect(find.text('1 of 3'), findsOneWidget);
    await tester.drag(deck, const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);
    await tester.fling(deck, const Offset(-60, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('3 of 3'), findsOneWidget);
    await tester.drag(deck, const Offset(-250, 0));
    await tester.pumpAndSettle();
    expect(find.text('3 of 3'), findsOneWidget);
    await tester.drag(deck, const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);
    await tester.drag(deck, const Offset(-40, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous card'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsOneWidget);
  });

  testWidgets('fullscreen hides the private label', (tester) async {
    await launch(tester, [entry('Secret nickname', bank: 'RHB')]);
    await tester.tap(find.bySemanticsLabel('QR for Secret nickname'));
    await tester.pumpAndSettle();
    expect(find.byType(Presentation), findsOneWidget);
    expect(find.text('Secret nickname'), findsNothing);
    expect(find.text('Share PNG'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Secret nickname'), findsOneWidget);
  });

  testWidgets('fullscreen saves the shared image to the gallery', (
    tester,
  ) async {
    final card = entry('Lunch', bank: 'RHB', name: 'Ali');
    await launch(tester, [card]);
    final folder = (await tester.runAsync(Vault.file))!.parent.path;
    Uint8List? saved;
    var allowed = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(bridge, (
      call,
    ) async {
      if (call.method == 'directory') return folder;
      if (call.method != 'save') return null;
      saved = call.arguments as Uint8List;
      return allowed;
    });
    await tester.tap(find.bySemanticsLabel('QR for Ali'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await work(tester);
    verify(SymbolData(saved!, card.code.words, ''));
    expect(find.text('Saved to your gallery'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Saved to your gallery'), findsNothing);
    allowed = false;
    await tester.tap(find.text('Save'));
    await work(tester);
    expect(find.textContaining('Not saved.'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('search, choose, filter, clear and delete', (tester) async {
    await launch(tester, [entry('Lunch'), entry('Rent'), entry('Snacks')]);
    await tester.tap(find.byTooltip('Search all cards'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'rent');
    await tester.pumpAndSettle();
    expect(find.text('Snacks'), findsNothing);
    await tester.tap(find.text('Rent'));
    await tester.pumpAndSettle();
    expect(find.byType(Presentation), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Search all cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Favorite').last);
    await work(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Favorites'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Snacks'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 1'), findsOneWidget);
    expect(find.text('1 code · Favorites'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear filter'));
    await tester.pumpAndSettle();
    expect(find.text('3 of 3'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.ensureVisible(find.text('Delete card'));
    await tester.pump();
    await tester.tap(find.text('Delete card'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pump();
    await work(tester);
    expect(find.text('2 of 2'), findsOneWidget);
    expect((await tester.runAsync(Vault.load))!.map((c) => c.label), [
      'Lunch',
      'Rent',
    ]);
  });

  testWidgets('sections stay separate and an empty one explains itself', (
    tester,
  ) async {
    await launch(tester, [entry('Mine')]);
    double middle(Finder f) => tester.getCenter(f).dx;
    final add = middle(find.byTooltip('Add a QR code'));
    expect(add, tester.getCenter(find.byType(Scaffold)).dx);
    expect(middle(find.text('Share')), lessThan(add));
    expect(middle(find.text('Edit')), greaterThan(add));
    await tester.tap(find.text('Others'));
    await tester.pumpAndSettle();
    expect(find.text('Who do you pay often?'), findsOneWidget);
    expect(find.text('Mine'), findsNothing);
    expect(find.text('Gallery'), findsOneWidget);
    await tester.tap(find.text('My QR'));
    await tester.pumpAndSettle();
    expect(find.text('Mine'), findsOneWidget);
  });

  testWidgets('changing the theme repaints the ground behind the stack', (
    tester,
  ) async {
    await launch(tester, [entry('One', bank: 'RHB')]);
    Color ground() =>
        (tester
                    .widget<AnimatedContainer>(
                      find.byType(AnimatedContainer).first,
                    )
                    .decoration!
                as BoxDecoration)
            .color!;
    expect(ground().computeLuminance(), greaterThan(.7));
    await tester.tap(find.byTooltip('Wallet settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(ground().computeLuminance(), lessThan(.1));
  });

  testWidgets('only real DuitNow codes carry the national QR wording', (
    tester,
  ) async {
    final real = entry('A', text: national, bank: 'Maybank');
    final other = entry('B', text: 'WIFI:S:home;;', bank: 'Maybank');
    expect(isDuitNow(real), isTrue);
    expect(isDuitNow(other), isFalse);
    for (final card in [real, other]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 350,
              height: 500,
              child: WalletCard(card, () {}, () {}),
            ),
          ),
        ),
      );
      expect(
        find.text('MALAYSIA NATIONAL QR'),
        card == real ? findsOneWidget : findsNothing,
      );
    }
  });

  testWidgets('large text on a small phone does not overflow', (tester) async {
    await launch(tester, [
      entry(
        'A long private label',
        text: national,
        bank: 'Standard Chartered',
        name: 'A Very Long Recipient Name Sdn Bhd',
      ),
      entry('Two'),
    ]);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in const [Size(320, 568), Size(740, 360)]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byTooltip('Search all cards'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('a DuitNow stand still decodes after export', () async {
    final card = entry(
      'A',
      text: national,
      bank: 'Maybank',
      name: 'Sample Name',
    );
    verify(SymbolData(await shareImage(card), card.code.words, ''));
  });
}
