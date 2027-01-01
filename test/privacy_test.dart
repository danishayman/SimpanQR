import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:simpanqr/main.dart';
import 'package:simpanqr/scanner/scan.dart';
import 'package:simpanqr/vault/vault.dart';
import 'package:simpanqr/wallet/design.dart';
import 'scan_test.dart' show sample;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bus = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => bus.setMockMethodCallHandler(bridge, null));
  testWidgets('moving an existing card keeps its details', (tester) async {
    final code = SymbolData(renderGrid(sample('friend')), '', 'friend');
    final card = CardData(code, 'Friend', '', 1, displayName: 'Aina');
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
    await tester.ensureVisible(find.text('Others').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Others').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(moved?.section, Section.others);
    expect(moved?.displayName, 'Aina');
    expect(moved?.label, 'Friend');
  });
  testWidgets('changing the bank leaves no old bank name in the notes', (
    tester,
  ) async {
    final code = SymbolData(renderGrid(sample('friend')), '', 'friend');
    CardData? saved;
    await tester.binding.setSurfaceSize(const Size(390, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (ctx) => TextButton(
                onPressed: () async {
                  saved = await editor(
                    ctx,
                    CardData(code, 'Maybank', '', 1, bank: 'Maybank'),
                  );
                },
                child: const Text('Edit'),
              ),
        ),
      ),
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Maybank'), findsNothing);
    await tester.tap(find.byTooltip('CIMB'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved?.bank, 'CIMB');
    expect(saved?.label, 'CIMB');
  });
  testWidgets('adding shows the original image, which can be enlarged', (
    tester,
  ) async {
    final code = SymbolData(renderGrid(sample('shop')), '', 'shop');
    Widget page(Uint8List? photo) => MaterialApp(
      home: EditorPage(
        CardData(code, '', 'Other', 0),
        null,
        photo != null,
        null,
        photo: photo,
      ),
    );
    await tester.pumpWidget(page(code.png));
    expect(find.byType(SourcePhoto).hitTestable(), findsOneWidget);
    await tester.tap(find.byType(SourcePhoto));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.text('Add card'), findsOneWidget);
    await tester.pumpWidget(page(null));
    expect(find.byType(SourcePhoto), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('locked startup never asks for wallet data', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'mended': 'yes', 'lock': 'yes'});
    final calls = <String>[];
    bus.setMockMethodCallHandler(bridge, (call) async {
      calls.add(call.method);
      return null;
    });
    await tester.pumpWidget(const Wallet());
    await tester.pumpAndSettle();
    expect(find.text('Unlock SimpanQR'), findsOneWidget);
    expect(find.text('Gallery'), findsNothing);
    // Asking whether a widget was tapped or an image shared gives nothing away.
    expect(calls, everyElement(isIn(['opened', 'arrived'])));
  });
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
