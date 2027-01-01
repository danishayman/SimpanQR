import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/main.dart';
import 'package:simpanqr/vault/vault.dart';
import 'package:simpanqr/wallet/card_list.dart';
import 'package:simpanqr/wallet/design.dart';
import 'package:simpanqr/wallet/stack.dart';
import 'package:simpanqr/wallet/theme.dart';
import 'stack_test.dart' show entry, launch, work;

void main() {
  final list = find.byType(CardList), stack = find.byType(CardStack);
  Finder row(String text) =>
      find.descendant(of: list, matching: find.text(text));

  Future<void> press(WidgetTester tester, Finder what) async {
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  Future<void> restart(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const Wallet());
    await work(tester);
  }

  testWidgets('cards come first, and the button remembers the other view', (
    tester,
  ) async {
    await launch(tester, [entry('One'), entry('Two', section: Section.others)]);
    expect(stack, findsOneWidget);
    await press(tester, find.byTooltip('Show as list'));
    expect(stack, findsNothing);
    expect(row('One'), findsOneWidget);
    expect(row('Two'), findsNothing);
    await press(tester, find.text('Others'));
    expect(row('Two'), findsOneWidget);
    await restart(tester);
    expect(list, findsOneWidget);
    await press(tester, find.byTooltip('Show as cards'));
    await restart(tester);
    expect(stack, findsOneWidget);
  });

  testWidgets('the button and the setting always agree', (tester) async {
    await launch(tester, [entry('One')]);
    await press(tester, find.byTooltip('Wallet settings'));
    Finder pill(String text) => find.widgetWithText(Pill, text);
    expect(tester.widget<Pill>(pill('Cards')).selected, isTrue);
    await press(tester, pill('List'));
    expect(tester.widget<Pill>(pill('List')).selected, isTrue);
    await restart(tester);
    expect(list, findsOneWidget);
    await press(tester, find.byTooltip('Show as cards'));
    await press(tester, find.byTooltip('Wallet settings'));
    expect(tester.widget<Pill>(pill('Cards')).selected, isTrue);
    await press(tester, pill('List'));
    await tester.tapAt(const Offset(200, 10));
    await tester.pumpAndSettle();
    expect(list, findsOneWidget);
  });

  testWidgets('twenty cards scroll, and one tap opens the code', (
    tester,
  ) async {
    await launch(tester, [
      for (var i = 1; i <= 20; i++) entry('Card $i', name: 'Name $i'),
    ]);
    await press(tester, find.byTooltip('Show as list'));
    expect(row('Card 9'), findsOneWidget, reason: 'nine fit on a phone');
    await tester.drag(list, const Offset(0, -2000));
    await tester.pumpAndSettle();
    final last = tester.getRect(row('Card 20'));
    final add = tester.getRect(find.byTooltip('Add a QR code'));
    expect(last.bottom, lessThan(add.top), reason: 'not under the button');
    await press(tester, row('Card 20'));
    final shown = tester.widget<Presentation>(find.byType(Presentation));
    expect(shown.item.label, 'Card 20');
    await press(tester, find.byTooltip('Close'));
    expect(row('Card 20'), findsOneWidget, reason: 'keeps its place');
    await press(tester, find.byTooltip('Show as cards'));
    expect(find.text('20 of 20'), findsOneWidget);
  });

  testWidgets('the button and the count stay put between views', (
    tester,
  ) async {
    await launch(tester, [entry('One'), entry('Two')]);
    final cards = tester.getCenter(find.byTooltip('Show as list'));
    final tune = tester.getRect(find.byTooltip('Wallet settings'));
    expect(cards.dx, closeTo(tune.center.dx, 1));
    expect(cards.dy, greaterThan(tune.bottom), reason: 'on its own row');
    expect(find.text('2 codes'), findsOneWidget);
    expect(tester.getCenter(find.text('1 of 2')).dx, closeTo(195, 1));
    await press(tester, find.byTooltip('Show as list'));
    final rows = tester.getCenter(find.byTooltip('Show as cards'));
    expect((cards - rows).distance, lessThan(1));
    expect(find.text('2 codes'), findsOneWidget);
  });

  testWidgets('a row can be edited and starred', (tester) async {
    await launch(tester, [entry('One'), entry('Two')]);
    await press(tester, find.byTooltip('Show as list'));
    await press(tester, find.byTooltip('Options for Two'));
    await tester.tap(find.text('Favorite'));
    await work(tester);
    expect(find.bySemanticsLabel(RegExp('In favorites')), findsOneWidget);
    await press(tester, find.byTooltip('Options for Two'));
    expect(find.text('Unfavorite'), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await work(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Notes'),
      'Changed',
    );
    await tester.tap(find.text('Save'));
    await work(tester);
    expect(row('Changed'), findsOneWidget);
    expect(row('Two'), findsNothing);
  });

  testWidgets('favorites can be cleared from the list', (tester) async {
    await launch(tester, [entry('One'), entry('Two').update(star: true)]);
    await press(tester, find.byTooltip('Show as list'));
    await press(tester, find.byTooltip('Search all cards'));
    await press(tester, find.widgetWithText(Pill, 'Favorites'));
    await press(tester, find.byType(BackButton));
    expect(row('One'), findsNothing);
    expect(find.text('1 code · Favorites'), findsOneWidget);
    await press(tester, find.byTooltip('Clear filter'));
    expect(row('One'), findsOneWidget);
  });

  testWidgets('a card added below the fold is scrolled into view', (
    tester,
  ) async {
    final cards = [for (var i = 1; i <= 20; i++) entry('Card $i')];
    Widget page(List<CardData> items, String current) => MaterialApp(
      home: Scaffold(
        body: CardList(
          items,
          current: current,
          onOpen: (_) {},
          onAction: (_, __) {},
        ),
      ),
    );
    await tester.pumpWidget(page(cards, cards.first.id));
    final added = entry('New');
    await tester.pumpWidget(page([...cards, added], added.id));
    await tester.pumpAndSettle();
    expect(row('New').hitTestable(), findsOneWidget);
  });

  testWidgets('large text on a small phone fits', (tester) async {
    await launch(tester, [
      entry('A very long note about lunch', bank: 'CIMB', name: 'Kak Yah'),
      entry('Two'),
    ]);
    await tester.binding.setSurfaceSize(const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byTooltip('Show as list'));
    await press(tester, find.byTooltip('Show as list'));
    expect(tester.takeException(), isNull);
    await press(tester, find.byTooltip('Wallet settings'));
    expect(tester.takeException(), isNull);
  });
}
