import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/repositories.dart';
import '../theme/app_colors.dart';

/// First-launch step after the scheduling-mode choice: many people
/// install PrayAndShare because they were invited to a circle, so
/// let them enter the invite code right here instead of hunting for
/// the join button on Prayer Circles. Skipping is one tap.
class InviteCodeScreen extends StatefulWidget {
  const InviteCodeScreen({
    super.key,
    required this.uid,
    required this.email,
    required this.onDone,
  });

  final String uid;
  final String email;
  final VoidCallback onDone;

  @override
  State<InviteCodeScreen> createState() => _InviteCodeScreenState();
}

class _InviteCodeScreenState extends State<InviteCodeScreen> {
  final _codeController = TextEditingController();
  bool _joining = false;
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    if (_joining) return;
    setState(() {
      _joining = true;
      _error = null;
    });
    try {
      final circleName = await CircleRepository(FirebaseFirestore.instance)
          .joinCircle(
        uid: widget.uid,
        email: widget.email,
        code: _codeController.text,
      );
      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
            contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
            actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
            title: const Text('Welcome to the Circle'),
            content: Text(
              'You have joined "$circleName". Its shared prayer '
              'items are on Prayer Items, under Circle Items.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
      widget.onDone();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _joining = false;
        _error = e is StateError
            ? e.message
            : e is FirebaseException
                ? 'Could not join: ${e.code}'
                : 'Could not join. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 24, 6, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset('assets/icon/prayandshare_icon.png',
                        width: 72, height: 72),
                    const SizedBox(height: 16),
                    const Text('Were you invited to a prayer circle?',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(
                      'Enter the invite code from your invitation and '
                      'you will join that circle now. The code only '
                      'works for the invited email address — you are '
                      'signed in as ${widget.email}.',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _codeController,
                      textCapitalization: TextCapitalization.characters,
                      autocorrect: false,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 3),
                      decoration: const InputDecoration(
                        labelText: 'Invite code',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _join(),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                              color: Colors.red, fontWeight: FontWeight.bold),
                        ),
                      ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _joining ? null : _join,
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brand),
                      child: Text(_joining ? 'Joining...' : 'Join Circle'),
                    ),
                    TextButton(
                      onPressed: _joining ? null : widget.onDone,
                      child: const Text('Skip — I was not invited'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
