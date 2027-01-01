import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simpanqr/main.dart';
import 'package:simpanqr/vault/vault.dart';
import 'package:simpanqr/wallet/choose.dart';
import 'package:simpanqr/wallet/design.dart';
import 'package:simpanqr/wallet/premium.dart';
import 'package:simpanqr/wallet/widgets.dart';
import 'stack_test.dart' show entry, launch, work;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Google Play's answers. Anything left out cannot be reached.
  Future<void> store(WidgetTester tester, Map<String, Object?> answers) async {
    final folder = (await tester.runAsync(Vault.file))!.parent.path;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      bridge,
      (call) async =>
          call.method == 'directory' ? folder : answers[call.method],
    );
  }

  Future<void> restart(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const Wallet());
    await work(tester);
  }

  Future<void> press(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await work(tester);
  }

  final add = find.byTooltip('Add a QR code');
  final three = [entry('One'), entry('Two'), entry('Three')];

  testWidgets('the third code is free and the fourth needs Premium', (
    tester,
  ) async {
    await launch(tester, three.take(2).toList());
    await press(tester, add);
    expect(find.text('Gallery'), findsOneWidget);

    await launch(tester, three);
    await restart(tester);
    await store(tester, {'price': 'RM4.90', 'buy': 'cancelled'});
    await press(tester, add);
    expect(find.byType(PremiumPage), findsOneWidget);
    expect(find.textContaining('used the 3 codes'), findsOneWidget);
    await press(tester, find.text('Get Premium for RM4.90'));
    expect(find.text('Room for all your QR codes'), findsOneWidget);

    await store(tester, {'buy': 'pending'});
    await press(tester, find.text('Get Premium for RM4.90'));
    expect(find.textContaining('payment is pending'), findsOneWidget);
    expect(await Premium.stored(), isFalse);

    await store(tester, {'buy': 'yes', 'owned': 'yes'});
    await press(tester, find.text('Get Premium for RM4.90'));
    expect(find.text('Premium is active'), findsOneWidget);
    await tester.pageBack();
    await work(tester);
    // Adding goes on where it stopped.
    expect(find.text('Gallery'), findsOneWidget);
    expect(await Premium.stored(), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the list view has the same limit', (tester) async {
    await launch(tester, three);
    await press(tester, find.byTooltip('Show as list'));
    await press(tester, add);
    expect(find.byType(PremiumPage), findsOneWidget);
    await tester.pageBack();
    await work(tester);
    expect(find.text('Gallery'), findsNothing);
  });

  testWidgets('leaving the Premium page adds nothing', (tester) async {
    await launch(tester, three);
    await press(tester, add);
    // Not installed from Google Play, or no Google Play at all.
    expect(find.textContaining('Cannot reach Google Play'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await tester.pageBack();
    await work(tester);
    expect(find.text('Gallery'), findsNothing);
  });

  /// Opens the app with an image shared from another app.
  Future<void> shared(WidgetTester tester, Map<String, Object?> answers) async {
    final folder = (await tester.runAsync(Vault.file))!.parent.path;
    final image = entry('', text: 'from a friend').code.png;
    final once = <String, Object?>{'arrived': true, 'shared': image};
    await tester.pumpWidget(const SizedBox());
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      bridge,
      (call) async =>
          call.method == 'directory'
              ? folder
              : once.remove(call.method) ?? answers[call.method],
    );
    await tester.pumpWidget(const Wallet());
  }

  /// Scanning runs on its own, so this waits for what it opens.
  Future<void> appears(WidgetTester tester, Finder f) async {
    for (var i = 0; i < 200 && f.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    await work(tester);
    expect(f, findsOneWidget);
  }

  final editing = find.byType(EditorPage);

  testWidgets('a shared image over the limit needs Premium', (tester) async {
    await launch(tester, three);
    await shared(tester, {'price': 'RM4.90', 'buy': 'yes', 'owned': 'no'});
    await appears(tester, find.byType(PremiumPage));
    expect(find.textContaining('used the 3 codes'), findsOneWidget);
    expect(editing, findsNothing);
    await tester.pageBack();
    await work(tester);
    expect(editing, findsNothing);
    expect((await tester.runAsync(Vault.load))!, hasLength(3));

    await shared(tester, {'price': 'RM4.90', 'buy': 'yes'});
    await appears(tester, find.byType(PremiumPage));
    await press(tester, find.text('Get Premium for RM4.90'));
    await tester.pageBack();
    // The image was kept, so adding goes on.
    await appears(tester, editing);
  });

  testWidgets('a shared image within the limit is free', (tester) async {
    await launch(tester, three.take(2).toList());
    await shared(tester, {});
    await appears(tester, editing);
    expect(find.byType(PremiumPage), findsNothing);
  });

  testWidgets('codes over the limit stay after a refund', (tester) async {
    await launch(tester, [...three, entry('Four'), entry('Five')]);
    await Vault.storage.write(key: 'premium', value: 'yes');
    // Google Play cannot be asked, so the last answer counts.
    await restart(tester);
    await press(tester, add);
    expect(find.text('Gallery'), findsOneWidget);
    await store(tester, {'owned': 'no'});
    await restart(tester);
    expect(await Premium.stored(), isFalse);
    expect(find.text('1 of 5'), findsOneWidget);
    await tester.tap(find.byTooltip('Favorite').hitTestable().first);
    await work(tester);
    final kept = (await tester.runAsync(Vault.load))!;
    expect(kept, hasLength(5));
    expect(kept.where((c) => c.favorite), hasLength(1));
    await press(tester, add);
    expect(find.byType(PremiumPage), findsOneWidget);
  });

  testWidgets('settings show Premium, and a purchase can be restored', (
    tester,
  ) async {
    await launch(tester, three);
    await store(tester, {'price': 'RM4.90', 'owned': 'no'});
    await press(tester, find.byTooltip('Wallet settings'));
    await tester.tap(find.text('Premium'));
    // The wallet behind shows a progress bar, so this never settles.
    Future<void> wait() async {
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait();
    final restore = find.text('Restore purchase');
    await tester.ensureVisible(restore);
    await tester.tap(restore);
    await wait();
    expect(find.textContaining('No purchase found'), findsOneWidget);
    await store(tester, {'owned': 'yes'});
    await tester.ensureVisible(restore);
    await tester.tap(restore);
    await wait();
    expect(find.text('Premium is active'), findsOneWidget);
    expect(await Premium.stored(), isTrue);
  });

  testWidgets('the widget pop-up can lead to Premium', (tester) async {
    await launch(tester, three);
    await store(tester, {'opened': 'premium', 'price': 'RM4.90'});
    await restart(tester);
    expect(find.byType(PremiumPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('iPhone has no purchase and no limit', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await launch(tester, three);
    await press(tester, add);
    expect(find.text('Gallery'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  Future<void> sheet(
    WidgetTester tester, {
    Choice? choice,
    bool taken = false,
    ValueChanged<Choice>? onChanged,
    VoidCallback? onDone,
    VoidCallback? onPremium,
    double scale = 1,
  }) async {
    final size = scale == 1 ? const Size(390, 844) : const Size(780, 360);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var now = choice;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(scale),
          ),
          child: StatefulBuilder(
            builder:
                (_, refresh) => ChooseSheet(
                  key: UniqueKey(),
                  cards: three,
                  choice: now,
                  premium: false,
                  taken: taken,
                  onPremium: onPremium,
                  onChanged: (c) {
                    refresh(() => now = c);
                    onChanged?.call(c);
                  },
                  onDone: onDone ?? () {},
                  onRetry: () {},
                  onClose: () {},
                ),
          ),
        ),
      ),
    );
  }

  testWidgets('a free widget shows one code', (tester) async {
    Choice? choice;
    var done = 0, offers = 0;
    await sheet(
      tester,
      choice: const Choice.favorites(),
      onChanged: (c) => choice = c,
      onDone: () => done++,
      onPremium: () => offers++,
    );
    expect(find.text('Favorites'), findsNothing);
    await tester.tap(find.text('Show in widget'));
    expect(done, 0, reason: 'favorites came with Premium');
    for (final c in three.take(2)) {
      await tester.tap(find.text(c.label));
      await tester.pumpAndSettle();
      expect(choice!.ids, {c.id});
    }
    await tester.tap(find.text('Show in widget'));
    expect(done, 1);
    await tester.tap(find.text('Show several codes'));
    expect(offers, 1);
  });

  testWidgets('a second free widget offers Premium', (tester) async {
    var offers = 0;
    await sheet(tester, taken: true, onPremium: () => offers++);
    expect(find.text('One'), findsNothing);
    await tester.tap(find.text('See Premium'));
    expect(offers, 1);
    await sheet(tester, taken: true, scale: 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Premium page fits large text on a small phone', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final bus = tester.binding.defaultBinaryMessenger;
    bus.setMockMethodCallHandler(
      bridge,
      (call) async => call.method == 'price' ? 'RM4.90' : null,
    );
    addTearDown(() => bus.setMockMethodCallHandler(bridge, null));
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: PremiumPage(
            owned: false,
            onBuy: () async => Deal.failed,
            onRestore: () async => null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Get Premium for RM4.90'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('both setup scripts add the same Android libraries', () {
    final pattern = RegExp(r'[\w.]+:[\w-]+:\d[\w.-]+');
    Set<String> libraries(String path) => {
      for (final m in pattern.allMatches(File(path).readAsStringSync())) m[0]!,
    };
    expect(libraries('tool/setup.sh'), hasLength(2));
    expect(libraries('tool/setup.ps1'), libraries('tool/setup.sh'));
  });
}
