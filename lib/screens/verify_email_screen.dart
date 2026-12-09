import 'package:flutter/material.dart';

import '../theme/app_text.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.email,
    required this.onResend,
    required this.onCheckVerified,
    required this.onSignOut,
  });

  final String email;
  final Future<void> Function() onResend;
  final Future<bool> Function() onCheckVerified;
  final Future<void> Function() onSignOut;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _busy = false;
  String? _message;

  Future<void> _check() async {
    setState(() => _busy = true);
    final verified = await widget.onCheckVerified();
    if (mounted) {
      setState(() {
        _busy = false;
        _message = verified ? null : 'Not verified yet. Check your email.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PrayAndShare')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Verify your email', style: AppText.title),
            const SizedBox(height: 12),
            Text(
              'We sent a verification link to ${widget.email}. Open it, then check again.',
              style: AppText.body,
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(_message!, style: AppText.body),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _check,
              child: const Text('I verified'),
            ),
            TextButton(
              onPressed: _busy ? null : widget.onResend,
              child: const Text('Resend verification email'),
            ),
            TextButton(
              onPressed: _busy ? null : widget.onSignOut,
              child: const Text('Sign out'),
            ),
          ],
        ),
      ),
    );
  }
}
