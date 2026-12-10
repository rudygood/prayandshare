import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/repositories.dart';
import '../models/prayer_models.dart';
import '../theme/app_colors.dart';
import '../widgets/app_header_title.dart';

class CircleDetailScreen extends StatefulWidget {
  const CircleDetailScreen({
    super.key,
    required this.uid,
    required this.authorName,
    required this.names,
    required this.circleId,
  });

  final String uid;
  final String authorName;
  final Map<String, String> names;
  final String circleId;

  @override
  State<CircleDetailScreen> createState() => _CircleDetailScreenState();
}

class _CircleDetailScreenState extends State<CircleDetailScreen> {
  final _emailController = TextEditingController();
  String? _lastCode;
  String? _lastCodeEmail;
  bool _creatingInvite = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  CircleRepository get _repo => CircleRepository(FirebaseFirestore.instance);

  String _memberName(String memberId) {
    final live = widget.names[memberId];
    if (live != null && live.isNotEmpty) return live;
    if (memberId == widget.uid && widget.authorName.isNotEmpty) {
      return widget.authorName;
    }
    return 'Unknown';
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

  Future<bool> _confirm(String title, String body, String action) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  Future<void> _createInvite(PrayerCircle circle) async {
    final email = _emailController.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      await _showError(
        'Invite by Email',
        StateError('Enter the email address of the person you are inviting.'),
      );
      return;
    }
    setState(() => _creatingInvite = true);
    try {
      final code = await _repo.createInvite(
        circle: circle,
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: Image.asset('assets/icon/prayandshare_icon.png'),
        ),
        title: const AppHeaderTitle(tabLabel: 'Prayer Circles'),
        backgroundColor: theme.colorScheme.tertiary,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _repo.watchCircle(widget.circleId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load this circle: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.data!.exists) {
            return const Center(child: Text('This circle no longer exists.'));
          }
          final circle = circleFromDoc(snapshot.data!);
          final isOwner = circle.ownerId == widget.uid;
          final isAdmin = circle.adminIds.contains(widget.uid);
          final canManage = isOwner || isAdmin;
          return ListView(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 6, 2),
                child: Text(
                  circle.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                child: Text(
                  '${circle.memberIds.length} Members',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _sectionHeader('Members'),
              for (final memberId in circle.memberIds)
                Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    minVerticalPadding: 6,
                    title: Text(
                      _memberName(memberId),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      memberId == circle.ownerId
                          ? 'Owner'
                          : circle.adminIds.contains(memberId)
                              ? 'Admin'
                              : 'Member',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: _memberActions(circle, memberId, isOwner, canManage),
                  ),
                ),
              if (canManage) ...[
                _sectionHeader('Invite by Email'),
                Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'The invitation is tied to one email address. '
                          'Only that person, signed in with that verified '
                          'email, can use the code. It works once and '
                          'expires in 10 days.',
                          style: TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'Email address',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed:
                              _creatingInvite ? null : () => _createInvite(circle),
                          child: Text(
                            _creatingInvite ? 'Creating...' : 'Create Invite Code',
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
                            'Send this code to that person yourself, '
                            'for example by text or email.',
                            style: TextStyle(fontSize: 13),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                _sectionHeader('Pending Invites'),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _repo.watchInvites(circle.id),
                  builder: (context, inviteSnapshot) {
                    if (inviteSnapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          'Could not load invites: ${inviteSnapshot.error}',
                          style: const TextStyle(color: Colors.red),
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
                    if (invites.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.fromLTRB(6, 4, 6, 8),
                        child: Text(
                          'No pending invites.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (final invite in invites)
                          Card(
                            margin: const EdgeInsets.only(bottom: 6),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              minVerticalPadding: 6,
                              title: Text(
                                invite.emailLower,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                'Code ${invite.code} • ${_expiryLabel(invite)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: IconButton(
                                tooltip: 'Revoke invite',
                                icon: const Icon(Icons.cancel_outlined,
                                    color: Colors.red),
                                onPressed: () async {
                                  final ok = await _confirm(
                                    'Revoke Invite?',
                                    'The code for ${invite.emailLower} will '
                                        'no longer work.',
                                    'REVOKE',
                                  );
                                  if (!ok) return;
                                  try {
                                    await _repo.revokeInvite(invite.code);
                                  } catch (e) {
                                    await _showError(
                                      'Could Not Revoke Invite',
                                      e,
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
              const SizedBox(height: 16),
              if (!isOwner)
                OutlinedButton(
                  onPressed: () async {
                    final ok = await _confirm(
                      'Leave Circle?',
                      'You will no longer see shared items from '
                          '"${circle.name}".',
                      'LEAVE',
                    );
                    if (!ok) return;
                    try {
                      await _repo.leaveCircle(circle.id, widget.uid);
                      if (context.mounted) Navigator.pop(context);
                    } catch (e) {
                      await _showError('Could Not Leave Circle', e);
                    }
                  },
                  child: const Text('Leave Circle'),
                ),
              if (isOwner)
                OutlinedButton(
                  onPressed: () async {
                    final ok = await _confirm(
                      'Delete Circle?',
                      '"${circle.name}" will be deleted for every member. '
                          'Shared items stay with their authors, but the '
                          'circle itself is gone.',
                      'DELETE',
                    );
                    if (!ok) return;
                    try {
                      await _repo.deleteCircle(circle.id);
                      if (context.mounted) Navigator.pop(context);
                    } catch (e) {
                      await _showError('Could Not Delete Circle', e);
                    }
                  },
                  child: const Text(
                    'Delete Circle',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionHeader(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 4),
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

  Widget? _memberActions(
    PrayerCircle circle,
    String memberId,
    bool isOwner,
    bool canManage,
  ) {
    if (memberId == circle.ownerId) return null;
    final isMemberAdmin = circle.adminIds.contains(memberId);
    final actions = <Widget>[];
    if (isOwner) {
      actions.add(
        IconButton(
          tooltip: isMemberAdmin ? 'Remove admin' : 'Make admin',
          icon: Icon(
            isMemberAdmin ? Icons.shield : Icons.shield_outlined,
            color: AppColors.brand,
          ),
          onPressed: () async {
            try {
              await _repo.setAdmin(circle.id, memberId, !isMemberAdmin);
            } catch (e) {
              await _showError('Could Not Change Admin', e);
            }
          },
        ),
      );
    }
    if (canManage && memberId != widget.uid) {
      actions.add(
        IconButton(
          tooltip: 'Remove member',
          icon: const Icon(Icons.person_remove_outlined, color: Colors.red),
          onPressed: () async {
            final ok = await _confirm(
              'Remove Member?',
              '${_memberName(memberId)} will no longer see shared items '
                  'from "${circle.name}".',
              'REMOVE',
            );
            if (!ok) return;
            try {
              await _repo.removeMember(circle.id, memberId);
            } catch (e) {
              await _showError('Could Not Remove Member', e);
            }
          },
        ),
      );
    }
    if (actions.isEmpty) return null;
    return Row(mainAxisSize: MainAxisSize.min, children: actions);
  }
}
