import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/main.dart';
import 'package:simpanqr/vault/vault.dart';
import 'package:simpanqr/wallet/banks.dart';
import 'package:simpanqr/wallet/design.dart';
import 'package:simpanqr/wallet/marks.dart';
import 'package:simpanqr/wallet/welcome.dart';
import 'stack_test.dart' show entry, launch, work;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final label = find.widgetWithText(TextFormField, 'Notes');
  final display = find.widgetWithText(TextFormField, 'Display name');

  Future<CardData? Function()> add(
    WidgetTester tester, {
    Section section = Section.mine,
    Size size = const Size(390, 1200),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    CardData? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (ctx) => TextButton(
                onPressed: () async {
                  saved = await editor(
                    ctx,
                    entry('', section: section),
                    fresh: true,
                    owner: 'Danish',
                  );
                },
                child: const Text('Open'),
              ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return () => saved;
  }

  String name(WidgetTester tester) =>
      tester.widget<TextFormField>(display).controller!.text;
  String bank(WidgetTester tester) =>
      tester.widget<BankPicker>(find.byType(BankPicker)).current;

  testWidgets('Keep in comes first and decides the default name', (
    tester,
  ) async {
    await add(tester);
    expect(
      tester.getTopLeft(find.text('Keep in')).dy,
      lessThan(tester.getTopLeft(label).dy),
    );
    expect(find.text('Category'), findsNothing);
    expect(name(tester), 'Danish');
    await tester.enterText(display, 'Danish A');
    await tester.tap(find.text('Others').first);
    await tester.pumpAndSettle();
    expect(name(tester), isEmpty);
    await tester.enterText(display, 'Aina');
    await tester.tap(find.text('My QR'));
    await tester.pumpAndSettle();
    expect(name(tester), 'Danish A');
    await tester.tap(find.text('Others').first);
    await tester.pumpAndSettle();
    expect(name(tester), 'Aina');
  });

  testWidgets('adding from Others starts without a name', (tester) async {
    await add(tester, section: Section.others);
    expect(name(tester), isEmpty);
  });

  testWidgets('the label suggests a bank until one is picked by hand', (
    tester,
  ) async {
    final saved = await add(tester);
    expect(
      tester.getSize(find.byType(BankPicker)).height,
      lessThan(190),
      reason: 'three rows',
    );
    await tester.enterText(label, 'Maybank');
    await tester.pumpAndSettle();
    expect(bank(tester), 'Maybank');
    await tester.enterText(label, 'Lunch');
    await tester.pumpAndSettle();
    expect(bank(tester), isEmpty);
    await tester.tap(find.byTooltip('CIMB'));
    await tester.pumpAndSettle();
    expect(bank(tester), 'CIMB');
    await tester.enterText(label, 'Maybank');
    await tester.pumpAndSettle();
    expect(bank(tester), 'CIMB');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved()?.bank, 'CIMB');
    expect(saved()?.displayName, 'Danish');
    expect(topBanks, contains('CIMB'));
  });

  testWidgets('banks sit under Keep in, with Others for any other code', (
    tester,
  ) async {
    final saved = await add(tester);
    double top(Finder f) => tester.getTopLeft(f).dy;
    final others = find.widgetWithText(OutlinedButton, 'Others');
    expect(
      top(find.byType(BankPicker)),
      greaterThan(top(find.text('Keep in'))),
    );
    expect(top(find.byType(BankPicker)), lessThan(top(label)));
    expect(top(others), lessThan(top(display)));
    expect(top(display), lessThan(top(label)));
    await tester.tap(find.byTooltip('CIMB'));
    await tester.tap(others);
    await tester.enterText(label, 'Maybank stall');
    await tester.pumpAndSettle();
    expect(bank(tester), isEmpty, reason: 'chosen by hand');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved()?.bank, isEmpty);
    expect(saved()?.label, 'Maybank stall');
    expect(saved()?.section, Section.mine);
  });

  testWidgets('the first launch asks for a name once', (tester) async {
    await launch(tester, [entry('One')]);
    FlutterSecureStorage.setMockInitialValues(
      {...await Vault.storage.readAll()}..remove('welcomed'),
    );
    Future<void> restart() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const Wallet());
      await work(tester);
    }

    await restart();
    expect(find.byType(Welcome), findsOneWidget);
    await tester.enterText(find.byType(TextField), ' Danish ');
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await work(tester);
    expect(find.byType(Welcome), findsNothing);
    expect(find.text('One'), findsOneWidget);
    await restart();
    expect(find.byType(Welcome), findsNothing);
    await tester.tap(find.byTooltip('Wallet settings'));
    await tester.pumpAndSettle();
    expect(find.text('Danish'), findsOneWidget);
  });

  testWidgets('the welcome page can be skipped and fits large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? result;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Welcome((name) => result = name),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Skip for now'));
    await tester.tap(find.text('Skip for now'));
    expect(result, isEmpty);
  });
}
