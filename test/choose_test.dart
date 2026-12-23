import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/vault/vault.dart';
import 'package:simpanqr/wallet/choose.dart';
import 'package:simpanqr/wallet/design.dart';
import 'package:simpanqr/wallet/widgets.dart';
import 'stack_test.dart' show entry;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bus = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final mine = entry('Mine', bank: 'Maybank', name: 'Danish');
  final star = entry('Star').update(star: true);
  final friend = entry('Friend', section: Section.others);
  final cards = [mine, star, friend];

  test('a choice survives storage and follows the wallet', () {
    List<CardData> shown(Choice c) => Choice.read('$c').from(cards);
    expect(shown(const Choice.favorites()), [star]);
    expect(shown(const Choice.of(Section.mine)), [mine, star]);
    expect(shown(const Choice.of(Section.others)), [friend]);
    expect(shown(Choice.only({friend.id, mine.id})), [mine, friend]);
    expect(shown(const Choice.only({})), isEmpty);
    expect(() => Choice.read('unknown'), throwsFormatException);
  });

  testWidgets('a widget gets notes and names, but not the decoded text', (
    tester,
  ) async {
    final row = (await widgetCards([mine])).single;
    expect(row.keys, {'id', 'png', 'bank', 'logo', 'color', 'notes', 'name'});
    expect((row['notes'], row['name']), (mine.label, mine.displayName));
    expect(row.values, isNot(contains(mine.code.text)));

    // Nothing is said twice.
    Future<(Object?, Object?)> text(CardData c) async {
      final row = (await widgetCards([c])).single;
      return (row['notes'], row['name']);
    }

    expect(await text(entry('RHB', bank: 'RHB', name: 'Ali')), ('', 'Ali'));
    expect(await text(entry('Ali', bank: 'RHB', name: 'Ali')), ('', 'Ali'));
    expect(await text(entry('Co-op', bank: 'Co-op')), ('Co-op', ''));
  });

  testWidgets('the pop-up offers favorites, sections or single codes', (
    tester,
  ) async {
    Choice? choice;
    var done = 0;
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder:
              (_, refresh) => ChooseSheet(
                cards: cards,
                choice: choice,
                onChanged: (c) => refresh(() => choice = c),
                onDone: () => done++,
                onRetry: () {},
                onClose: () {},
              ),
        ),
      ),
    );
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Show in widget'));
    expect(done, 0, reason: 'nothing chosen yet');
    await tap(find.text('Favorites'));
    expect('$choice', 'favorites');
    await tap(find.text('Friend'));
    await tap(find.text('Mine'));
    expect(choice!.ids, {friend.id, mine.id});
    await tap(find.text('Friend'));
    expect(choice!.ids, {mine.id});
    await tap(find.text('Show in widget'));
    expect(done, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('placed widgets get the cards they were set to', (tester) async {
    addTearDown(() => bus.setMockMethodCallHandler(bridge, null));
    final sent = <Map<Object?, Object?>>[];
    bus.setMockMethodCallHandler(bridge, (call) async {
      if (call.method == 'widgets') return {7: 'favorites'};
      if (call.method == 'widget') sent.add(call.arguments as Map);
      return null;
    });
    await publishWidgets([star, mine]);
    expect(sent.single['id'], 7);
    expect(sent.single['choice'], 'favorites');
    expect(sent.single['cards'], hasLength(1));
  });

  testWidgets('the pop-up stays usable with large text in landscape', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(780, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Choice? choice;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(780, 360),
            textScaler: TextScaler.linear(2),
          ),
          child: ChooseSheet(
            cards: cards,
            choice: null,
            onChanged: (c) => choice = c,
            onDone: () {},
            onRetry: () {},
            onClose: () {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Friend'), 60);
    await tester.ensureVisible(find.text('Friend'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Friend'));
    expect(choice!.ids, {friend.id});
  });

  testWidgets('a long emoji name cannot lock the wallet', (tester) async {
    CardData? saved;
    await tester.binding.setSurfaceSize(const Size(390, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (ctx) => TextButton(
                onPressed:
                    () async =>
                        saved = await editor(
                          ctx,
                          entry(''),
                          fresh: true,
                          owner: '👨‍👩‍👧‍👦' * 80,
                        ),
                child: const Text('Open'),
              ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved!.label, '👨‍👩‍👧‍👦' * 7);
    expect(CardData.read(saved!.toJson(), false).label, saved!.label);
  });

  testWidgets('a card can be saved without typing anything', (tester) async {
    CardData? saved;
    await tester.binding.setSurfaceSize(const Size(390, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (ctx) => TextButton(
                onPressed:
                    () async =>
                        saved = await editor(ctx, entry(''), fresh: true),
                child: const Text('Open'),
              ),
        ),
      ),
    );
    for (final bank in ['', 'CIMB']) {
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      if (bank.isNotEmpty) await tester.tap(find.byTooltip(bank));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(saved?.label, bank.isEmpty ? 'QR code' : bank);
    }
  });
}
