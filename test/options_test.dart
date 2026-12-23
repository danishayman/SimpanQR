import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/wallet/theme.dart';
import 'stack_test.dart' show entry, launch;

void main() {
  testWidgets('a screen reader hears which option is selected', (tester) async {
    final handle = tester.ensureSemantics();
    var picked = '';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Track([
            Pill('Daily', true, () => picked = 'Daily'),
            Pill('Work', false, () => picked = 'Work'),
          ]),
        ),
      ),
    );
    for (final (label, selected) in [('Daily', true), ('Work', false)]) {
      expect(
        tester.getSemantics(find.widgetWithText(Pill, label)),
        // Its replacement is missing from the Flutter version CI uses.
        // ignore: deprecated_member_use
        containsSemantics(
          label: label,
          isButton: true,
          isSelected: selected,
          hasTapAction: true,
        ),
      );
    }
    await tester.tap(find.text('Work'));
    expect(picked, 'Work');
    handle.dispose();
  });

  testWidgets('a screen reader hears which tab is open', (tester) async {
    final handle = tester.ensureSemantics();
    await launch(tester, [entry('One', bank: 'RHB')]);
    for (final (label, selected) in [
      ('My QR codes', true),
      ('Others', false),
    ]) {
      expect(
        tester.getSemantics(find.text(label)),
        // Its replacement is missing from the Flutter version CI uses.
        // ignore: deprecated_member_use
        containsSemantics(label: label, isButton: true, isSelected: selected),
      );
    }
    handle.dispose();
  });
}
