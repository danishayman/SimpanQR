import 'package:cryptography/cryptography.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/main.dart';
import 'package:simpanqr/vault/vault.dart';
import 'package:simpanqr/wallet/cards_page.dart';
import 'package:simpanqr/wallet/design.dart';
import 'package:simpanqr/wallet/theme.dart';
import 'package:simpanqr/wallet/widgets.dart';
import 'lock_test.dart' show prompt;
import 'stack_test.dart' show entry, launch, work;

/// Leaves the app like the system's file screens do, and picks nothing.
class _Picker extends FilePicker {
  _Picker(this.visit);
  final void Function() visit;
  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    dynamic Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = false,
    int compressionQuality = 0,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    visit();
    return null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a category travels with its cards and its widget', () async {
    final family = Section.named(' Family ');
    expect(family.title, 'Family');
    final card = entry('Aina', section: family);
    final key = SecretKey(randomBytes(32));
    final copy = (await openVault(await seal([card], key), key)).single;
    expect(copy.section, family);
    expect(copy.section.title, 'Family');
    expect(Choice.read('${Choice.of(family)}').from([card, entry('Mine')]), [
      card,
    ]);
    expect(() => Section.read('nope', 'Family'), throwsFormatException);
    expect(() => Section.read(family.id, null), throwsFormatException);
  });

  testWidgets('add, use, rename and delete a category', (tester) async {
    await launch(tester, [entry('One'), entry('Two')]);
    Future<void> press(Finder f) async {
      await tester.tap(f);
      await tester.pump();
      await work(tester);
    }

    // While editing, the new category is chosen at once.
    await press(find.text('Edit'));
    await press(find.text('New category'));
    await tester.enterText(find.byType(TextFormField).last, 'others');
    await press(find.text('Add'));
    expect(find.text('You already have this category'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, 'Family');
    await press(find.text('Add'));
    expect(
      tester.widget<SectionPicker>(find.byType(SectionPicker)).section.title,
      'Family',
    );
    await press(find.text('Save'));
    expect(find.text('1 of 1'), findsOneWidget);
    expect(find.text('Family'), findsOneWidget);

    await press(find.byTooltip('Wallet settings'));
    await tester.ensureVisible(find.text('Categories'));
    await press(find.text('Categories'));
    await press(find.byTooltip('Rename Family'));
    await tester.enterText(find.byType(TextFormField), 'Home');
    await press(find.text('Save'));
    var cards = (await tester.runAsync(Vault.load))!;
    expect(cards.map((c) => c.section.title), ['Home', 'My QR']);

    await press(find.byTooltip('Delete Home'));
    expect(find.text('Its card moves to Others.'), findsOneWidget);
    await press(find.text('Delete'));
    cards = (await tester.runAsync(Vault.load))!;
    expect(cards.map((c) => c.section), [Section.others, Section.mine]);
    expect(await tester.runAsync(() => Vault.sections(cards)), Section.fixed);
    expect(find.byTooltip('Delete Home'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Others can be renamed, deleted and added again', (tester) async {
    await launch(tester, [entry('One'), entry('Two', section: Section.others)]);
    Future<void> press(Finder f) async {
      await tester.tap(f);
      await tester.pump();
      await work(tester);
    }

    Future<List<String>> titles() async =>
        (await tester.runAsync(
          () async => [
            for (final s in await Vault.sections(await Vault.load())) s.title,
          ],
        ))!;

    await press(find.byTooltip('Wallet settings'));
    await tester.ensureVisible(find.text('Categories'));
    await press(find.text('Categories'));
    expect(find.byTooltip('Rename My QR'), findsNothing);
    expect(find.byTooltip('Delete My QR'), findsNothing);
    await press(find.byTooltip('Rename Others'));
    await tester.enterText(find.byType(TextFormField), 'Friends');
    await press(find.text('Save'));
    expect(await titles(), ['My QR', 'Friends']);

    await press(find.byTooltip('Delete Friends'));
    expect(find.text('Its card moves to My QR.'), findsOneWidget);
    await press(find.text('Delete'));
    expect(await titles(), ['My QR']);
    final cards = (await tester.runAsync(Vault.load))!;
    expect(cards.map((c) => c.section), [Section.mine, Section.mine]);

    await press(find.text('New category'));
    await tester.enterText(find.byType(TextFormField), 'Others');
    await press(find.text('Add'));
    expect(await titles(), ['My QR', 'Others']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('categories can be dragged into another order', (tester) async {
    await launch(tester, [entry('One'), entry('Two', section: Section.others)]);
    final family = Section.named('Family');
    await tester.runAsync(() async {
      // As stored by 1.6.1 and 1.6.2, without My QR.
      await Vault.storage.write(
        key: 'sections',
        value:
            '{"all":[{"id":"others","title":"Others"},'
            '{"id":"${family.id}","title":"Family"}]}',
      );
      expect(await Vault.sections([]), [Section.mine, Section.others, family]);
    });
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const Wallet());
    await work(tester);
    await tester.tap(find.byTooltip('Wallet settings'));
    await work(tester);
    await tester.ensureVisible(find.text('Categories'));
    await tester.tap(find.text('Categories'));
    await work(tester);

    Future<void> drag(String title, double rows) async {
      final row = tester.getSize(find.byType(ListTile).first).height;
      final finger = await tester.startGesture(
        tester.getCenter(
          find.descendant(
            of: find.widgetWithText(ListTile, title),
            matching: find.byIcon(Icons.drag_handle),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 10; i++) {
        await finger.moveBy(Offset(0, row * rows / 10));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await finger.up();
      await tester.pumpAndSettle();
      await work(tester);
    }

    Future<List<String>> titles() async =>
        (await tester.runAsync(
          () async => [
            for (final s in await Vault.sections(await Vault.load())) s.title,
          ],
        ))!;

    await drag('Family', -2.2);
    expect(await titles(), ['Family', 'My QR', 'Others']);
    await drag('My QR', 1.2);
    expect(await titles(), ['Family', 'Others', 'My QR']);

    // The tabs follow after a restart, which still opens on My QR.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const Wallet());
    await work(tester);
    double left(String title) =>
        tester.getTopLeft(find.widgetWithText(TextButton, title)).dx;
    expect(left('Family'), lessThan(left('Others')));
    expect(left('Others'), lessThan(left('My QR')));
    expect(find.text('One'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wallet from 1.6.0 keeps Others and its categories', (
    tester,
  ) async {
    final work = Section.named('Work');
    await launch(tester, [entry('One')]);
    await tester.runAsync(() async {
      await Vault.storage.write(
        key: 'sections',
        value: '[{"id":"${work.id}","title":"Work"}]',
      );
      expect(await Vault.sections([]), [Section.mine, Section.others, work]);
      // A renamed Others keeps its name in a backup.
      final friends = entry('A', section: const Section('others', 'Friends'));
      final key = SecretKey(randomBytes(32));
      final copy = await openVault(await seal([friends], key), key);
      expect((await Vault.named(copy)).single.section.title, 'Friends');
    });
  });

  testWidgets('many categories scroll instead of shrinking', (tester) async {
    final many = [
      for (final n in ['Family', 'Work', 'Shops', 'Friends']) Section.named(n),
    ];
    await launch(tester, [
      entry('One'),
      for (final s in many) entry(s.title, section: s),
    ]);
    expect(tester.getSize(find.text('My QR')).height, greaterThan(20));
    await tester.ensureVisible(find.text('Friends'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Friends'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('picking an image does not lock the app, leaving does', (
    tester,
  ) async {
    await launch(tester, [entry('One')]);
    await tester.runAsync(() => Vault.setLock(true));
    await tester.pumpWidget(const SizedBox());
    final bus = tester.binding.defaultBinaryMessenger;
    bus.setMockMethodCallHandler(prompt, (call) async => true);
    addTearDown(() => bus.setMockMethodCallHandler(prompt, null));
    await tester.pumpWidget(const Wallet());
    await work(tester);
    await tester.tap(find.text('Unlock SimpanQR'));
    await work(tester);

    void visit() {
      for (final s in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
    }

    FilePicker.platform = _Picker(visit);
    await tester.tap(find.byTooltip('Add a QR code'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gallery'));
    await work(tester);
    expect(find.text('Unlock SimpanQR'), findsNothing);
    expect(find.text('1 of 1'), findsOneWidget);

    visit();
    await work(tester);
    expect(find.text('Unlock SimpanQR'), findsOneWidget);
  });

  testWidgets('search covers every category, or just one', (tester) async {
    final family = Section.named('Family');
    await launch(tester, [
      entry('Aina', section: family),
      entry('Lunch'),
      entry('Rent', section: Section.others),
    ]);
    Future<void> press(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    Finder pill(String text) =>
        find.descendant(of: find.byType(Pill), matching: find.text(text));
    Finder card(String label) =>
        find.descendant(of: find.byType(CardsPage), matching: find.text(label));
    void shows(List<String> labels) {
      for (final label in ['Aina', 'Lunch', 'Rent']) {
        expect(
          card(label),
          labels.contains(label) ? findsOneWidget : findsNothing,
        );
      }
    }

    await press(find.byTooltip('Search all cards'));
    shows(['Aina', 'Lunch', 'Rent']);
    await press(pill('Others'));
    shows(['Rent']);
    await press(pill('My QR'));
    shows(['Lunch']);
    await press(pill('Family'));
    shows(['Aina']);
    await press(find.byTooltip('Favorite'));
    await work(tester);
    await press(pill('Favorites'));
    shows(['Aina']);
    await press(pill('All'));
    shows(['Aina', 'Lunch', 'Rent']);

    // A card from another category opens there.
    await tester.enterText(find.byType(TextField), 'aina');
    await tester.pumpAndSettle();
    shows(['Aina']);
    await press(card('Aina'));
    await press(find.byTooltip('Close'));
    expect(find.byType(CardsPage), findsNothing);
    expect(find.bySemanticsLabel('QR for Aina'), findsOneWidget);
    expect(find.text('1 of 1'), findsOneWidget);
  });

  testWidgets('search opens from an empty category', (tester) async {
    await launch(tester, [entry('Lunch')]);
    await tester.tap(find.text('Others'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search all cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lunch'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('QR for Lunch'), findsOneWidget);
  });
}
