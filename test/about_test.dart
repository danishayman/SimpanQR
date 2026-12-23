import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/wallet/about.dart';
import 'stack_test.dart' show entry, launch;

void main() {
  test('the version shown is the one being released', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('\nversion: $version+'),
    );
  });

  testWidgets('settings lead to the privacy policy and licenses', (
    tester,
  ) async {
    await launch(tester, [entry('One', bank: 'RHB')]);
    await tester.tap(find.byTooltip('Wallet settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('About and privacy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About and privacy'));
    // The wallet behind shows a progress bar, so this never settles.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Your privacy'), findsOneWidget);
    expect(find.textContaining('/privacy.html'), findsOneWidget);
    expect(find.textContaining(contact), findsOneWidget);
    expect(find.text('Open source licenses'), findsOneWidget);
  });
}
