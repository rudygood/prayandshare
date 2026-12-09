import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_text.dart';
import '../version.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.email,
    required this.onSignOut,
    required this.onDeleteAccount,
  });

  final String email;
  final Future<void> Function() onSignOut;
  final Future<void> Function(String password) onDeleteAccount;

  Future<void> _confirmDelete(BuildContext context) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete account?'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Password'),
            obscureText: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    try {
      await onDeleteAccount(controller.text);
    } on FirebaseAuthException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Delete failed.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PrayAndShare')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('PrayAndShare', style: AppText.title),
            const SizedBox(height: 12),
            Text('Signed in as $email', style: AppText.body),
            const SizedBox(height: 24),
            FilledButton(onPressed: onSignOut, child: const Text('Sign out')),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => _confirmDelete(context),
              child: const Text('Delete account'),
            ),
            const Spacer(),
            Text(versionStamp, style: AppText.small),
          ],
        ),
      ),
    );
  }
}
