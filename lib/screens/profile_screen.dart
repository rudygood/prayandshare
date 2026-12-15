import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/repositories.dart';
import '../theme/app_text.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.uid, required this.email, required this.displayName});

  final String uid;
  final String email;
  final String displayName;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.displayName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Name Required'),
          content: const Text(
            'Your display name cannot be empty. Other members see it on '
            'prayer items and notes you share.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }
    setState(() => _saving = true);
    await ProfileRepository(
      FirebaseFirestore.instance,
    ).saveDisplayName(widget.uid, name);
    try {
      await FirebaseAuth.instance.currentUser?.updateDisplayName(name);
    } catch (_) {}
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        title: const Text('Profile', style: AppText.appBarTitle),
        backgroundColor: theme.colorScheme.primary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ACCOUNT EMAIL',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Color(0xFF616161), letterSpacing: 1.1),
            ),
            const SizedBox(height: 8),
            Text(widget.email.isEmpty ? 'Anonymous User' : widget.email, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 24),
            const Text(
              'DISPLAY NAME',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Color(0xFF616161), letterSpacing: 1.1),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('SAVE PROFILE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }
}
