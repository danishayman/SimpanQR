import 'package:flutter/material.dart';
import '../vault/vault.dart' show bridge;

/// Matches pubspec.yaml. A test fails when they differ.
const version = '1.8.0';
const site = 'danishayman.github.io/SimpanQR';

/// The app cannot go online, so what matters is readable here. The full pages
/// open in the browser. The contact email is only there, so it can change
/// without an app update.
const _parts = [
  (
    'Your privacy',
    'SimpanQR has no account, server, ads or tracking. The developer does not collect or receive your QR codes, photos, names or notes. The app does not connect to the internet.',
  ),
  (
    'What stays on this device',
    'Your QR codes, the original images you picked, names, notes, categories and settings. The wallet and original images are encrypted. Fingerprint and face checks are done by your device, and SimpanQR never sees that data.',
  ),
  (
    'What leaves the app',
    'Only what you send out yourself: a code you share, an image you save to your gallery, or a backup you export. The app you choose then handles it under its own privacy policy. Images in your gallery are not encrypted.',
  ),
  (
    'Widgets on Android',
    'A home screen widget shows the codes you chose to anyone who sees your screen, even while SimpanQR is locked. Remove the widget to delete its copies.',
  ),
  (
    'Premium on Android',
    'Google Play takes the payment, and SimpanQR asks the Google Play app on your device whether you own Premium. It never sees your payment details. The answer is kept on this device.',
  ),
  (
    'Deleting your data',
    'Delete a card to remove it and its original image. Uninstalling removes the wallet. Images you saved and backups you exported stay until you delete them. On iPhone and iPad, iOS may keep the wallet key, display name, category names and settings in its Keychain after you uninstall.',
  ),
  (
    'Before you pay',
    'SimpanQR stores pictures of QR codes. It does not make, receive or check payments. A bank name or logo on a card does not prove who owns the code. Always check the recipient in your banking app.',
  ),
  (
    'Banks and logos',
    'SimpanQR is independent. It is not affiliated with, endorsed by or sponsored by any bank, e-wallet or payment network. Names and logos belong to their owners and only help you tell your cards apart.',
  ),
];

/// Opens one of SimpanQR's own pages in the browser. Only the page's name goes
/// to the platform, so this can never open an address from a code.
Future<void> _open(BuildContext context, String page) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await bridge.invokeMethod<void>('page', page);
  } catch (_) {
    messenger.showSnackBar(
      SnackBar(content: Text('Open $site/$page.html in your browser.')),
    );
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final quiet = Theme.of(context).colorScheme.onSurfaceVariant;
    Widget part(String title, Widget body) => Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 6),
          body,
        ],
      ),
    );
    const text = TextStyle(fontSize: 16, height: 1.45);
    return Scaffold(
      appBar: AppBar(title: const Text('About and privacy')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (title, body) in _parts)
                    part(title, Text(body, style: text)),
                  part(
                    'Full policy, terms and help',
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('These open in your browser.', style: text),
                        for (final (name, page) in const [
                          ('Privacy policy', 'privacy'),
                          ('Terms of use', 'terms'),
                          ('Help and contact', 'support'),
                        ])
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(name),
                            trailing: const Icon(Icons.open_in_new, size: 20),
                            onTap: () => _open(context, page),
                          ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(64, 48),
                    ),
                    onPressed:
                        () => showLicensePage(
                          context: context,
                          applicationName: 'SimpanQR',
                          applicationVersion: version,
                        ),
                    child: const Text('Open source licenses'),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'SimpanQR $version',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: quiet),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
