import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/main.dart';
import 'package:simpanqr/vault/vault.dart';
import 'package:simpanqr/wallet/design.dart';
import 'lock_test.dart' show prompt;
import 'stack_test.dart' show entry, launch, work;

void main() {
  final one = entry('One'), two = entry('Two', section: Section.others);

  /// Hands over a tapped card once, as Android does.
  void tapWidget(WidgetTester tester, String folder, String id) {
    String? waiting = id;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(bridge, (
      call,
    ) async {
      if (call.method == 'directory') return folder;
      if (call.method != 'opened') return null;
      final now = waiting;
      waiting = null;
      return now;
    });
  }

  Future<String> folder(WidgetTester tester) async =>
      (await tester.runAsync(Vault.file))!.parent.path;
  String shown(WidgetTester tester) =>
      tester.widget<Presentation>(find.byType(Presentation)).item.id;

  void focus(WidgetTester tester, List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);

  testWidgets('a tapped code opens, also over one already open', (
    tester,
  ) async {
    await launch(tester, [one, two]);
    final path = await folder(tester);
    for (final card in [two, one]) {
      focus(tester, [AppLifecycleState.inactive]);
      tapWidget(tester, path, card.id);
      focus(tester, [AppLifecycleState.resumed]);
      await work(tester);
      expect(shown(tester), card.id);
    }
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(Presentation), findsNothing);
    expect(find.text('1 of 1'), findsOneWidget);
    // A card deleted since then opens the wallet only.
    focus(tester, [AppLifecycleState.inactive]);
    tapWidget(tester, path, entry('Gone').id);
    focus(tester, [AppLifecycleState.resumed]);
    await work(tester);
    expect(find.byType(Presentation), findsNothing);
  });

  testWidgets('a locked wallet asks once before showing the tapped code', (
    tester,
  ) async {
    await launch(tester, [one, two]);
    final path = await folder(tester);
    await tester.runAsync(() => Vault.setLock(true));
    await tester.pumpWidget(const SizedBox());
    tapWidget(tester, path, two.id);
    var asked = 0, allow = false;
    final bus = tester.binding.defaultBinaryMessenger;
    bus.setMockMethodCallHandler(prompt, (call) async {
      if (call.method != 'authenticate') return true;
      asked++;
      return allow;
    });
    addTearDown(() => bus.setMockMethodCallHandler(prompt, null));
    await tester.pumpWidget(const Wallet());
    await work(tester);
    focus(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await work(tester);
    expect(asked, 1, reason: 'cancelling must not ask again');
    expect(find.byType(Presentation), findsNothing);
    allow = true;
    await tester.tap(find.text('Unlock SimpanQR'));
    await work(tester);
    expect(shown(tester), two.id);
  });

  testWidgets('the original image is sealed, shown on edit and removed', (
    tester,
  ) async {
    await launch(tester, [one, two]);
    final path = await folder(tester);
    final bytes = one.code.png;
    await tester.runAsync(() async {
      await Vault.savePhoto(one.id, bytes);
      expect(await Vault.photo(one.id), bytes);
      expect(await Vault.photo(two.id), isNull);
      final file = File('$path/photo-${one.id}');
      expect(
        (await file.readAsBytes()).sublist(12, 20),
        isNot(bytes.sublist(0, 8)),
      );
      // Sealed for its own card, so it cannot stand in for another.
      await file.copy('$path/photo-${two.id}');
      await expectLater(Vault.photo(two.id), throwsA(anything));
      await File('$path/photo-${two.id}').delete();
    });
    await tester.tap(find.byTooltip('Edit'));
    await tester.pump();
    await work(tester);
    expect(find.byType(SourcePhoto), findsOneWidget);
    await tester.runAsync(() async {
      await Vault.save([one, two]);
      expect(File('$path/photo-${one.id}').existsSync(), isTrue);
      await Vault.save([two]);
      expect(File('$path/photo-${one.id}').existsSync(), isFalse);
    });
  });
}
