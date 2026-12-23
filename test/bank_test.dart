import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/scanner/scan.dart';
import 'package:simpanqr/vault/vault.dart';
import 'package:simpanqr/wallet/banks.dart';
import 'package:simpanqr/wallet/design.dart';
import 'scan_test.dart' show sample;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final grid = sample('Offline test fixture 1234');
  final decoded = decodeGrid(grid);
  final card = CardData(
    SymbolData(renderGrid(grid), decoded.$1, decoded.$2),
    'Private nickname',
    'Money',
    0,
  );
  test('older wallets do not export their private labels', () {
    final old =
        card.toJson()
          ..remove('bank')
          ..remove('displayName');
    final entry = CardData.read(old, false);
    expect(entry.displayName, isEmpty);
    expect(entry.bank, isEmpty);
    expect(banks.map((b) => b.name).toSet(), hasLength(banks.length));
  });
  test('a label naming a provider finds its style', () {
    for (final bank in banks) expect(bankIn(bank.name), bank);
    const labels = {
      'maybank savings': 'Maybank',
      'My TNG': "Touch 'n Go eWallet",
      'Touch n Go': "Touch 'n Go eWallet",
      'Boost': 'Boost',
      'Boost Bank': 'Boost Bank',
      'CIMB to Maybank': 'CIMB',
      'Hong Leong': 'Hong Leong Bank',
      'MAE': 'MAE',
      'my MAE by Maybank': 'MAE',
      'Shopee': 'ShopeePay',
    };
    labels.forEach((label, name) => expect(bankIn(label)?.name, name));
    for (final other in ['', 'Lunch', 'Mae', 'Grabowski', 'Boosted'])
      expect(bankIn(other), isNull, reason: other);
    expect(topBanks.every((n) => banks.any((b) => b.name == n)), isTrue);
  });
  test('every provider has a logo that fits its card', () async {
    for (final bank in banks) {
      final data = await rootBundle.load(bank.asset);
      final logo = readImage(data.buffer.asUint8List());
      expect(logo.width, greaterThan(logo.height), reason: bank.name);
      expect(logo.getPixel(0, 0).a, lessThan(255), reason: bank.name);
    }
  });
  testWidgets(
    'select a bank, preview a name and save without changing the payload',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(440, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      CardData? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder:
                  (ctx) => TextButton(
                    onPressed: () async {
                      saved = await editor(ctx, card);
                    },
                    child: const Text('Edit'),
                  ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Display name'),
        'Sample Name',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('See all'));
      await tester.tap(find.text('See all'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('RHB').last);
      await tester.pumpAndSettle();
      expect(find.text('Sample Name'), findsWidgets);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(saved?.bank, 'RHB');
      expect(saved?.displayName, 'Sample Name');
      expect(saved?.label, card.label);
      expect(saved?.code.words, card.code.words);
    },
  );
  test(
    'pink PNG, styled cards and display names preserve the original codewords',
    () async {
      for (final name in ['', ...banks.map((b) => b.name)]) {
        final entry = card.update(
          bank: name,
          displayName: name.isEmpty ? '' : 'Sample Recipient Name For Testing',
        );
        final png = await shareImage(entry);
        final result = readImage(png);
        final offset = (result.width - readImage(card.code.png).width) ~/ 2;
        expect(
          result.width,
          name.isEmpty
              ? readImage(card.code.png).width
              : readImage(card.code.png).width + 120,
        );
        final samplePixel = result.firstWhere(
          (p) => p.x > offset && p.r == 214 && p.g == 0 && p.b == 98,
        );
        expect(samplePixel.b, 98);
        verify(SymbolData(png, card.code.words, ''));
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
