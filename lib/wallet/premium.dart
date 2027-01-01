import 'package:flutter/material.dart';
import '../vault/vault.dart';
import 'theme.dart';
import 'widgets.dart';

/// What the free version holds. Codes over this stay usable, for example after
/// a restore. Only adding more needs Premium.
const freeCodes = 3;

enum Deal { bought, pending, cancelled, failed }

/// The one-time purchase. Google Play handles it, and the last answer is kept
/// on the device so Premium also works when Google Play cannot be asked.
abstract final class Premium {
  /// Only the Android version sells it. Elsewhere everything is included.
  static bool get sold => hasWidgets;

  static Future<bool> stored() async =>
      !sold || await Vault.storage.read(key: 'premium') == 'yes';

  static Future<void> _store(bool owned) => Vault.storage.write(
    key: 'premium',
    // Writing null removes the entry.
    value: owned ? 'yes' : null,
  );

  static Future<String?> _ask(String question) async {
    try {
      return await bridge.invokeMethod<String>(question);
    } catch (_) {
      return null;
    }
  }

  /// Asks Google Play, which also notices refunds. Null when it cannot answer,
  /// and then the stored answer stays.
  static Future<bool?> check() async {
    if (!sold) return true;
    final answer = await _ask('owned');
    if (answer == null) return null;
    final owned = answer == 'yes';
    if (owned != await stored()) await _store(owned);
    return owned;
  }

  /// In the buyer's currency. Null when it cannot be bought right now.
  static Future<String?> price() =>
      _ask('price').timeout(const Duration(seconds: 15), onTimeout: () => null);

  static Future<Deal> buy() async {
    final deal = switch (await _ask('buy')) {
      'yes' => Deal.bought,
      'pending' => Deal.pending,
      'cancelled' => Deal.cancelled,
      _ => Deal.failed,
    };
    if (deal == Deal.bought) await _store(true);
    return deal;
  }
}

class PremiumPage extends StatefulWidget {
  const PremiumPage({
    super.key,
    required this.owned,
    required this.onBuy,
    required this.onRestore,
    this.reason,
  });
  final bool owned;

  /// Why the page opened, when a limit was reached.
  final String? reason;
  final Future<Deal> Function() onBuy;

  /// Null when Google Play cannot be asked.
  final Future<bool?> Function() onRestore;

  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  late bool owned = widget.owned;
  bool busy = false;
  String? price, message;

  @override
  void initState() {
    super.initState();
    if (!owned) run(load);
  }

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      message = null;
    });
    await action();
    if (mounted) setState(() => busy = false);
  }

  Future<void> load() async {
    price = await Premium.price();
    if (price == null) {
      message =
          'Cannot reach Google Play. Check your connection and that SimpanQR was installed from Google Play.';
    }
  }

  Future<void> buy() async {
    final deal = await widget.onBuy();
    owned = deal == Deal.bought;
    message = switch (deal) {
      Deal.pending =>
        'Your payment is pending. Premium turns on once Google Play confirms it.',
      Deal.failed => 'The purchase did not go through. Try again.',
      _ => null,
    };
  }

  Future<void> restore() async {
    final found = await widget.onRestore();
    owned = found ?? owned;
    message = switch (found) {
      true => null,
      false =>
        'No purchase found. Use the Google account you bought Premium with.',
      null => 'Cannot reach Google Play. Try again later.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final quiet = Theme.of(context).colorScheme.onSurfaceVariant;
    const heading = TextStyle(fontSize: 18, fontWeight: FontWeight.w700);
    Widget part(IconData icon, String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Icon(icon),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(title, style: heading),
                Text(body, style: const TextStyle(fontSize: 16, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Premium')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: Emblem(width: 130)),
                  const SizedBox(height: 24),
                  Text(
                    owned ? 'Premium is active' : 'Room for all your QR codes',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.7,
                    ),
                  ),
                  if (owned || widget.reason != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      owned
                          ? 'Thank you for supporting SimpanQR.'
                          : widget.reason!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, height: 1.45),
                    ),
                  ],
                  const SizedBox(height: 28),
                  part(
                    Icons.qr_code_2_rounded,
                    'Up to $maxCodes QR codes',
                    'The free version saves $freeCodes.',
                  ),
                  part(
                    Icons.widgets_outlined,
                    'Unlimited widgets',
                    'Each can show several codes, your favorites or a category. The free version has one widget with one code.',
                  ),
                  part(
                    Icons.lock_outline,
                    'Free for everyone',
                    'App lock, backup, restore, sharing and no ads.',
                  ),
                  if (message != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          message!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16, height: 1.45),
                        ),
                      ),
                    ),
                  if (!owned) ...[
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(64, 56),
                      ),
                      onPressed:
                          busy ? null : () => run(price == null ? load : buy),
                      child: Text(
                        price != null
                            ? 'Get Premium for $price'
                            : busy
                            ? 'Asking Google Play'
                            : 'Try again',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'One payment through Google Play. Not a subscription.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: quiet),
                    ),
                    TextButton(
                      onPressed: busy ? null : () => run(restore),
                      child: const Text('Restore purchase'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
