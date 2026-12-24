import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/vault/vault.dart' show bridge;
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
    expect(find.textContaining('@'), findsNothing);
    expect(find.text('Open source licenses'), findsOneWidget);
  });

  testWidgets('the full pages open in the browser', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final opened = <Object?>[];
    var works = true;
    messenger.setMockMethodCallHandler(bridge, (call) async {
      expect(call.method, 'page');
      opened.add(call.arguments);
      if (!works) throw Exception('No browser');
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(bridge, null));
    await tester.pumpWidget(const MaterialApp(home: AboutPage()));
    for (final name in ['Privacy policy', 'Terms of use', 'Help and contact']) {
      await tester.ensureVisible(find.text(name));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }
    expect(opened, ['privacy', 'terms', 'support']);
    expect(find.byType(SnackBar), findsNothing);
    works = false;
    await tester.tap(find.text('Help and contact'));
    await tester.pumpAndSettle();
    expect(find.textContaining('/support.html'), findsOneWidget);
  });
}
