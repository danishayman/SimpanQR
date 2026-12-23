import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:simpanqr/main.dart';
import 'package:simpanqr/scanner/scan.dart';
import 'package:simpanqr/vault/vault.dart';
import 'package:simpanqr/wallet/design.dart';
import 'package:simpanqr/wallet/widgets.dart';
import 'scan_test.dart' show sample;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bus = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => bus.setMockMethodCallHandler(bridge, null));
  testWidgets('editing moves a contact and clears previously enabled widgets', (
    tester,
  ) async {
    final code = SymbolData(renderGrid(sample('friend')), '', 'friend');
    final card = CardData(code, 'Friend', 'People', 1, playlists: [1]);
    CardData? moved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder:
                (ctx) => TextButton(
                  onPressed: () async {
                    moved = await editor(ctx, card);
                  },
                  child: const Text('Edit'),
                ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Others'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Others'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(moved?.section, Section.others);
    expect(moved?.playlists, isEmpty);
    expect(moved?.label, 'Friend');
  });
  testWidgets('locked startup never asks for wallet or widget data', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({'lock': 'yes'});
    final calls = <String>[];
    bus.setMockMethodCallHandler(bridge, (call) async {
      calls.add(call.method);
      return null;
    });
    await tester.pumpWidget(const Wallet());
    await tester.pumpAndSettle();
    expect(find.text('Unlock SimpanQR'), findsOneWidget);
    expect(find.text('Gallery'), findsNothing);
    expect(calls, isEmpty);
  });
  test(
    'widget channel excludes private entries and clears revoked data',
    () async {
      final calls = <MethodCall>[];
      bus.setMockMethodCallHandler(bridge, (call) async {
        calls.add(call);
        return null;
      });
      final c = CardData(
        SymbolData(Uint8List.fromList([3]), 'sensitive', 'secret'),
        'Name',
        'Group',
        0,
      );
      final shown = c.update(
        lists: [1, 2],
        bank: 'RHB',
        displayName: 'Recipient',
      );
      await Vault.publish(await widgetCards([c, shown]));
      final row = (calls.single.arguments as List).single as Map;
      expect(row.keys.toSet(), {
        'lists',
        'png',
        'bank',
        'logo',
        'start',
        'end',
        'ink',
        'national',
      });
      expect(row['lists'], [1, 2]);
      expect(row['png'], [3]);
      expect(row['bank'], 'RHB');
      expect(row['logo'], isNotEmpty);
      for (final secret in ['Name', 'Group', 'Recipient', 'secret'])
        expect(row.values, isNot(contains(secret)));
      await Vault.publish(await widgetCards([c]));
      expect(calls.last.arguments, isEmpty);
      await Vault.publish([]);
      expect(calls.last.arguments, isEmpty);
    },
  );
  testWidgets('narrow card at double font size has labeled controls', (
    tester,
  ) async {
    final png = renderGrid(sample('a'));
    final card = CardData(
      SymbolData(png, '', ''),
      'A long but readable name',
      'Shopping',
      0,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Center(
            child: SizedBox(
              width: 270,
              height: 310,
              child: WalletCard(card, () {}, () {}),
            ),
          ),
        ),
      ),
    );
    expect(find.byTooltip('Favorite'), findsOneWidget);
    expect(
      find.bySemanticsLabel('QR for A long but readable name'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
