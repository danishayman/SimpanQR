import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/main.dart';
import 'package:simpanqr/vault/vault.dart';
import 'stack_test.dart' show entry, launch, work;

const prompt = MethodChannel('plugins.flutter.io/local_auth');

void main() {
  void focus(WidgetTester tester, AppLifecycleState state) =>
      tester.binding.handleAppLifecycleStateChanged(state);

  /// Android's prompt takes focus, then succeeds before the app has it back.
  Future<void> locked(WidgetTester tester) async {
    await launch(tester, [entry('One', bank: 'RHB')]);
    await tester.runAsync(() => Vault.setLock(true));
    await tester.pumpWidget(const SizedBox());
    final bus = tester.binding.defaultBinaryMessenger;
    bus.setMockMethodCallHandler(prompt, (call) async {
      if (call.method != 'authenticate') return true;
      focus(tester, AppLifecycleState.inactive);
      return true;
    });
    addTearDown(() {
      bus.setMockMethodCallHandler(prompt, null);
      focus(tester, AppLifecycleState.resumed);
    });
    await tester.pumpWidget(const Wallet());
    await work(tester);
    expect(find.text('Unlock SimpanQR'), findsOneWidget);
    await tester.tap(find.text('Unlock SimpanQR'));
    await work(tester);
    expect(find.text('My QR codes'), findsNothing);
  }

  testWidgets('a fingerprint unlocks once the prompt has closed', (
    tester,
  ) async {
    await locked(tester);
    focus(tester, AppLifecycleState.resumed);
    await work(tester);
    expect(find.text('Unlock SimpanQR'), findsNothing);
    expect(find.text('My QR codes'), findsOneWidget);
  });

  testWidgets('leaving during the prompt keeps the wallet locked', (
    tester,
  ) async {
    await locked(tester);
    focus(tester, AppLifecycleState.hidden);
    focus(tester, AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 6));
    focus(tester, AppLifecycleState.hidden);
    focus(tester, AppLifecycleState.inactive);
    focus(tester, AppLifecycleState.resumed);
    await work(tester);
    expect(find.text('Unlock SimpanQR'), findsOneWidget);
    expect(find.text('My QR codes'), findsNothing);
  });
}
