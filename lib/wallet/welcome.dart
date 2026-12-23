import 'package:flutter/material.dart';
import 'theme.dart';

/// Asked once, before the first card. The name fills in new personal cards.
class Welcome extends StatefulWidget {
  const Welcome(this.onDone, {super.key});

  /// Receives the trimmed name, or an empty string when skipped.
  final ValueChanged<String> onDone;
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  String name = '';

  void finish() {
    if (name.trim().isNotEmpty) widget.onDone(name.trim());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: Emblem(width: 150)),
                const SizedBox(height: 28),
                const Text(
                  'What name goes on your QR codes?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.7,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'We fill it in when you add your own codes. You can change it on any card. It stays on this device until you share a code.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, height: 1.45),
                ),
                const SizedBox(height: 24),
                TextField(
                  maxLength: 80,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(labelText: 'Display name'),
                  onChanged: (s) => setState(() => name = s),
                  onSubmitted: (_) => finish(),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 56),
                  ),
                  onPressed: name.trim().isEmpty ? null : finish,
                  child: const Text('Continue'),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => widget.onDone(''),
                  child: const Text('Skip for now'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
