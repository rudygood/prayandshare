import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/repositories.dart';
import '../models/prayer_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/app_header_title.dart';

class CircleInvitationsScreen extends StatefulWidget {
  const CircleInvitationsScreen({
    super.key,
    required this.uid,
    required this.authorName,
    required this.circle,
  });

  final String uid;
  final String authorName;
  final PrayerCircle circle;

  @override
  State<CircleInvitationsScreen> createState() =>
      _CircleInvitationsScreenState();
}

class _CircleInvitationsScreenState extends State<CircleInvitationsScreen> {
  final _emailController = TextEditingController();
  int _selectedTabIndex = 0;
  String? _lastCode;
  String? _lastCodeEmail;
  bool _creatingInvite = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  CircleRepository get _repo => CircleRepository(FirebaseFirestore.instance);

  /// Open the user's mail app with the invitation ready to send.
  /// PrayAndShare has no mail server of its own, so the invitation
  /// goes from the inviter's own email — which also means it arrives
  /// from a person the recipient knows.
  Future<void> _emailInvite(String email, String code) async {
    final subject = 'Join my PrayAndShare prayer circle';
    final body = 'Hello,\n\n'
        '${widget.authorName} has invited you to join the '
        '"${widget.circle.name}" prayer circle on PrayAndShare.\n\n'
        'Your invitation code is: $code\n\n'
        'To join: install PrayAndShare, sign in with this email '
        'address ($email), tap the people button on Prayer Circles, '
        'and enter the code. The code works once and expires in '
        '10 days.\n';
    // Encode manually: Uri queryParameters encodes spaces as '+',
    // which some mail apps show literally in the message.
    final uri = Uri.parse(
      'mailto:$email'
      '?subject=${Uri.encodeComponent(subject)}'
      '&body=${Uri.encodeComponent(body)}',
    );
    final launched = await launchUrl(uri);
    if (!launched && mounted) {
      await _showError(
        'Could Not Open Mail',
        StateError(
            'No mail app could be opened. Copy the code and send it yourself.'),
      );
    }
  }

  Future<void> _showError(String title, Object error) async {
    final detail = error is FirebaseException
        ? error.code
        : error is StateError
            ? error.message
            : error.toString();
    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: Text(detail),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _createInvite() async {
    final email = _emailController.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      await _showError(
        'Invite Members by Email',
        StateError('Enter the email address of the person you are inviting.'),
      );
      return;
    }
    setState(() => _creatingInvite = true);
    try {
      final code = await _repo.createInvite(
        circle: widget.circle,
        inviterId: widget.uid,
        inviterName: widget.authorName,
        email: email,
      );
      if (!mounted) return;
      setState(() {
        _lastCode = code;
        _lastCodeEmail = email.toLowerCase();
        _emailController.clear();
      });
    } catch (e) {
      await _showError('Could Not Create Invite', e);
    } finally {
      if (mounted) setState(() => _creatingInvite = false);
    }
  }

  String _expiryLabel(CircleInvite invite) {
    final expires = invite.expiresAt;
    if (expires == null) return 'Pending';
    if (invite.isExpired) return 'Expired';
    return 'Expires ${expires.month}/${expires.day}/${expires.year}';
  }

  Widget _tabButton(String label, int index, ThemeData theme) {
    final isActive = _selectedTabIndex == index;
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark
        ? (isActive ? theme.colorScheme.primary : Colors.grey.shade900)
        : (isActive
            ? theme.colorScheme.primary.withValues(alpha: 0.1)
            : Colors.grey.shade50);
    final textColor = isDark
        ? (isActive ? Colors.white : Colors.white70)
        : (isActive ? theme.colorScheme.primary : Colors.black87);
    final borderColor = isDark
        ? (isActive ? theme.colorScheme.primary : Colors.grey.shade800)
        : (isActive ? theme.colorScheme.primary : Colors.grey.shade300);
    return InkWell(
      onTap: () => setState(() => _selectedTabIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isActive) ...[
                Icon(
                  Icons.check_circle,
                  size: 14,
                  color: isDark ? Colors.white : theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 4),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _inviteTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 24),
      children: [
        _sectionHeader('Invite Members by Email'),
        Card(
          margin: const EdgeInsets.only(bottom: 6),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'An invitation is tied to one email address. Only the '
                  'person signed in to PrayAndShare with that verified '
                  'email will be able to use the special code provided '
                  'in your invitation to join your circle. The code '
                  'works once and expires in 10 days.\n\n'
                  'IMPORTANT: If the person you are inviting already '
                  'has a PrayAndShare subscription, make sure you use '
                  'their sign in email to send their invitation.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  style: AppText.email,
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                  onPressed: _creatingInvite ? null : _createInvite,
                  child: Text(
                    _creatingInvite ? 'Creating...' : 'Create Invite Code',
                  ),
                  ),
                ),
                if (_lastCode != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Code for $_lastCodeEmail:',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        _lastCode!,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 4,
                          color: AppColors.brand,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy code',
                        icon: const Icon(Icons.copy),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: _lastCode!),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Invite code copied.'),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                  const Text(
                    'Tap Email Invitation to send this code from '
                    'your own mail app, or copy it and send it '
                    'yourself, for example by text.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: () => _emailInvite(_lastCodeEmail!, _lastCode!),
                      icon: const Icon(Icons.email),
                      label: const Text('Email Invitation'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _pendingTab(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _repo.watchInvites(widget.circle.id),
      builder: (context, inviteSnapshot) {
        if (inviteSnapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 24),
              child: Text(
                'Could not load invites: ${inviteSnapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }
        final invites = (inviteSnapshot.data?.docs ?? [])
            .map(inviteFromDoc)
            .where((invite) => invite.isPending)
            .toList()
          ..sort(
            (a, b) => (a.expiresAt ?? DateTime(2100))
                .compareTo(b.expiresAt ?? DateTime(2100)),
          );
        return ListView(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 24),
          children: [
            _sectionHeader('Pending Invites'),
            if (invites.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(0, 4, 0, 8),
                child: Text(
                  'No pending invites.',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              for (final invite in invites)
                Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                    minVerticalPadding: 6,
                    title: Text(
                      invite.emailLower,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Code ${invite.code} • ${_expiryLabel(invite)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Email invitation',
                          icon: const Icon(Icons.email),
                          onPressed: () =>
                              _emailInvite(invite.emailLower, invite.code),
                        ),
                        IconButton(
                      tooltip: 'Revoke invite',
                      icon: const Icon(
                        Icons.cancel_outlined,
                        color: Colors.red,
                      ),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (context) {
                            return AlertDialog(
                              title: const Text('Revoke Invite?'),
                              content: Text(
                                'The code for ${invite.emailLower} will '
                                'no longer work.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('CANCEL'),
                                ),
                                ElevatedButton(
                                  onPressed: () =>
                                      Navigator.pop(context, true),
                                  child: const Text('REVOKE'),
                                ),
                              ],
                            );
                          },
                        );
                        if (ok != true) return;
                        try {
                          await _repo.revokeInvite(invite.code);
                        } catch (e) {
                          await _showError('Could Not Revoke Invite', e);
                        }
                      },
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const AppHeaderTitle(tabLabel: 'Circle Invitations'),
        backgroundColor: theme.colorScheme.tertiary,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            color: theme.scaffoldBackgroundColor,
            child: Row(
              children: [
                Expanded(child: _tabButton('Invite', 0, theme)),
                const SizedBox(width: 6),
                Expanded(child: _tabButton('Pending', 1, theme)),
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _selectedTabIndex,
              children: [
                _inviteTab(context),
                _pendingTab(context),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
