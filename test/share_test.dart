import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/main.dart';
import 'package:simpanqr/vault/vault.dart';
import 'package:simpanqr/wallet/design.dart';
import 'package:simpanqr/wallet/welcome.dart';
import 'lock_test.dart' show prompt;
import 'stack_test.dart' show entry, launch, work;

void main() {
  final one = entry('One'), two = entry('Two', section: Section.others);
  final image = entry('', text: 'from a friend').code.png;

  void focus(WidgetTester tester, List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);

  /// Scanning runs on its own, with a moving bar until it is done.
  Future<void> scanned(WidgetTester tester) async {
    for (var i = 0; i < 200; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 20));
      if (i > 8 && find.byType(LinearProgressIndicator).evaluate().isEmpty) {
        break;
      }
      if (find.byType(EditorPage).evaluate().isNotEmpty) break;
    }
    await work(tester);
  }

  /// Whether the app has yet to hear about a shared image.
  var arrived = false;

  /// Hands over each shared image once, as Android does. Null cannot be read.
  Future<void> share(
    WidgetTester tester,
    Uint8List? bytes, [
    Uint8List? next,
  ]) async {
    final left = [bytes, if (next != null) next];
    final folder = (await tester.runAsync(Vault.file))!.parent.path;
    arrived = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(bridge, (
      call,
    ) async {
      switch (call.method) {
        case 'directory':
          return folder;
        case 'arrived':
          final now = arrived;
          arrived = false;
          return now;
        case 'shared':
          if (left.isEmpty) return null;
          return left.removeAt(0) ??
              (throw PlatformException(code: 'platform'));
      }
      return null;
    });
  }

  /// Shares to the app while it is running in the background.
  Future<void> shareOpen(WidgetTester tester, Uint8List? bytes) async {
    focus(tester, [AppLifecycleState.inactive]);
    await share(tester, bytes);
    focus(tester, [AppLifecycleState.resumed]);
    await scanned(tester);
  }

  final editing = find.byType(EditorPage);
  EditorPage page(WidgetTester tester) => tester.widget<EditorPage>(editing);

  testWidgets('a shared image starts in Others and can be moved', (
    tester,
  ) async {
    await launch(tester, [one, two]);
    // Anything open on top closes, so saving shows the new card.
    await tester.tap(find.bySemanticsLabel('QR for One'));
    await tester.pumpAndSettle();
    await shareOpen(tester, image);
    expect(page(tester).card.section, Section.others);
    expect(page(tester).card.code.text, 'from a friend');
    expect(page(tester).photo, image);
    await tester.tap(
      find.descendant(of: editing, matching: find.text('My QR')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Notes'),
      'Shared',
    );
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await scanned(tester);
    expect(editing, findsNothing);
    expect(find.byType(Presentation), findsNothing);
    expect(find.text('2 of 2'), findsOneWidget);
    final saved = (await tester.runAsync(Vault.load))!;
    expect(saved.map((c) => c.label), ['One', 'Two', 'Shared']);
    expect(saved.last.section, Section.mine);
    // Coming back later does not add it again.
    focus(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await work(tester);
    expect(editing, findsNothing);
  });

  testWidgets('without Others, it starts in the open category', (tester) async {
    await launch(tester, [one]);
    await tester.runAsync(() => Vault.setSections([Section.mine]));
    await tester.pumpWidget(const SizedBox());
    await share(tester, image);
    await tester.pumpWidget(const Wallet());
    await scanned(tester);
    expect(page(tester).card.section, Section.mine);
  });

  testWidgets('a locked wallet asks once and keeps the image until unlocked', (
    tester,
  ) async {
    await launch(tester, [one]);
    await tester.runAsync(() => Vault.setLock(true));
    await tester.pumpWidget(const SizedBox());
    await share(tester, image);
    var asked = 0, allow = false;
    final bus = tester.binding.defaultBinaryMessenger;
    bus.setMockMethodCallHandler(prompt, (call) async {
      if (call.method != 'authenticate') return true;
      asked++;
      return allow;
    });
    addTearDown(() => bus.setMockMethodCallHandler(prompt, null));
    await tester.pumpWidget(const Wallet());
    await scanned(tester);
    focus(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await work(tester);
    expect(asked, 1, reason: 'cancelling must not ask again');
    expect(editing, findsNothing);
    allow = true;
    await tester.tap(find.text('Unlock SimpanQR'));
    await scanned(tester);
    expect(editing, findsOneWidget);
  });

  testWidgets('an image shared during the unlock prompt is not missed', (
    tester,
  ) async {
    await launch(tester, [one]);
    await tester.runAsync(() => Vault.setLock(true));
    await tester.pumpWidget(const SizedBox());
    await share(tester, image);
    arrived = false;
    final bus = tester.binding.defaultBinaryMessenger;
    bus.setMockMethodCallHandler(prompt, (call) async {
      if (call.method == 'authenticate') {
        focus(tester, [AppLifecycleState.inactive]);
        arrived = true;
        focus(tester, [AppLifecycleState.resumed]);
      }
      return true;
    });
    addTearDown(() => bus.setMockMethodCallHandler(prompt, null));
    await tester.pumpWidget(const Wallet());
    await work(tester);
    await tester.tap(find.text('Unlock SimpanQR'));
    await scanned(tester);
    expect(editing, findsOneWidget);
  });

  testWidgets('two waiting images open one after the other', (tester) async {
    await launch(tester, [one]);
    await tester.pumpWidget(const SizedBox());
    await share(tester, image, two.code.png);
    await tester.pumpWidget(const Wallet());
    await scanned(tester);
    expect(page(tester).card.code.text, 'from a friend');
    await tester.tap(find.byType(CloseButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await scanned(tester);
    expect(page(tester).card.code.text, two.code.text);
  });

  testWidgets('a card being edited is finished first', (tester) async {
    await launch(tester, [one]);
    await tester.tap(find.text('Edit'));
    await tester.pump();
    await work(tester);
    final notes = find.widgetWithText(TextFormField, 'Notes');
    await tester.enterText(notes, 'Changed');
    await shareOpen(tester, image);
    expect(page(tester).card.id, one.id);
    expect(find.text('Changed'), findsWidgets);
    expect(find.textContaining('Finish this first'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await scanned(tester);
    expect(page(tester).card.code.text, 'from a friend');
    final saved = (await tester.runAsync(Vault.load))!;
    expect(saved.single.label, 'Changed');
  });

  testWidgets('the first launch asks for a name before the shared image', (
    tester,
  ) async {
    await launch(tester, []);
    FlutterSecureStorage.setMockInitialValues(
      {...await Vault.storage.readAll()}..remove('welcomed'),
    );
    await tester.pumpWidget(const SizedBox());
    await share(tester, image);
    await tester.pumpWidget(const Wallet());
    await scanned(tester);
    expect(find.byType(Welcome), findsOneWidget);
    expect(editing, findsNothing);
    await tester.tap(find.text('Skip for now'));
    await scanned(tester);
    expect(editing, findsOneWidget);
  });

  testWidgets('an image that cannot be read or decoded explains why', (
    tester,
  ) async {
    await launch(tester, [one]);
    await shareOpen(tester, null);
    expect(find.textContaining('Cannot read that file'), findsOneWidget);
    await shareOpen(tester, Uint8List.fromList([1, 2, 3]));
    expect(find.textContaining('Cannot decode image'), findsOneWidget);
    expect(editing, findsNothing);
    expect(find.text('One'), findsOneWidget);
  });
}
