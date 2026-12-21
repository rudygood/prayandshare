import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/repositories.dart';
import '../models/prayer_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/app_header_title.dart';
import '../widgets/profile_avatar.dart';
import 'circle_invitations_screen.dart';

class CircleDetailScreen extends StatefulWidget {
  const CircleDetailScreen({
    super.key,
    required this.uid,
    required this.authorName,
    required this.names,
    required this.photos,
    required this.circleId,
  });

  final String uid;
  final String authorName;
  final Map<String, String> names;
  final Map<String, String> photos;
  final String circleId;

  @override
  State<CircleDetailScreen> createState() => _CircleDetailScreenState();
}

class _CircleDetailScreenState extends State<CircleDetailScreen> {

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
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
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
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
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

  Future<void> _suggestMember(PrayerCircle circle) async {
    final controller = TextEditingController();
    final email = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          title: const Text('Member Suggestion'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Suggest someone for "${circle.name}". The circle '
                'owner and admins will see the suggestion and can '
                'send an invitation.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                style: AppText.email,
                decoration: const InputDecoration(
                  labelText: 'Email address',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(context, controller.text.trim()),
              child: const Text('SUGGEST'),
            ),
          ],
        );
      },
    );
    if (email == null || email.isEmpty) return;
    if (!email.contains('@') || !email.contains('.')) {
      await _showError(
        'Member Suggestion',
        StateError('Enter the email address of the person you are suggesting.'),
      );
      return;
    }
    try {
      await _repo.addSuggestion(
        circleId: circle.id,
        uid: widget.uid,
        suggesterName: widget.authorName,
        email: email,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Member suggestion sent.')),
        );
      }
    } catch (e) {
      await _showError('Could Not Send Suggestion', e);
    }
  }

  Widget _suggestionBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: Colors.amber.shade700,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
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
        title: const AppHeaderTitle(tabLabel: 'Prayer Circle'),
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
                child: Row(
                  children: [
                    Text(
                      'MEMBERS (${circle.memberIds.length})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    const Spacer(),
                    if (canManage)
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: _repo.watchSuggestions(circle.id),
                        builder: (context, suggestionSnapshot) {
                          final count =
                              suggestionSnapshot.data?.docs.length ?? 0;
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          CircleInvitationsScreen(
                                            uid: widget.uid,
                                            authorName: widget.authorName,
                                            circle: circle,
                                          ),
                                    ),
                                  );
                                },
                                child: const Text('Invitations'),
                              ),
                              if (count > 0) ...[
                                const SizedBox(width: 6),
                                _suggestionBadge(count),
                              ],
                            ],
                          );
                        },
                      ),
                  ],
                ),
              ),
              for (final memberId in circle.memberIds)
                Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                    child: Row(
                      children: [
                        ProfileAvatar(
                          name: _memberName(memberId),
                          photoUrl: widget.photos[memberId],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: memberId == widget.uid
                                ? () => _ownActions(circle, isOwner)
                                : null,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _memberName(memberId),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        memberId == circle.ownerId
                                            ? 'Owner'
                                            : circle.adminIds.contains(memberId)
                                                ? 'Admin'
                                                : 'Member',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    _memberActions(circle, memberId, isOwner,
                                            canManage) ??
                                        const SizedBox.shrink(),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Center(
                child: ElevatedButton(
                  onPressed: () => _suggestMember(circle),
                  child: const Text('Member Suggestion'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _ownActions(PrayerCircle circle, bool isOwner) async {
    final action = await showDialog<String>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
          title: Text(_memberName(widget.uid)),
          children: [
            if (!isOwner)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, 'leave'),
                child: const Text('Leave Circle'),
              ),
            if (isOwner)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, 'delete'),
                child: const Text(
                  'Delete Circle',
                  style: TextStyle(color: Colors.red),
                ),
              ),
          ],
        );
      },
    );
    if (action == 'leave') {
      final ok = await _confirm(
        'Leave Circle?',
        'You will no longer see shared items from "${circle.name}".',
        'LEAVE',
      );
      if (!ok) return;
      try {
        await _repo.leaveCircle(circle.id, widget.uid);
        if (mounted) Navigator.pop(context);
      } catch (e) {
        await _showError('Could Not Leave Circle', e);
      }
    } else if (action == 'delete') {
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
        if (mounted) Navigator.pop(context);
      } catch (e) {
        await _showError('Could Not Delete Circle', e);
      }
    }
  }

  Widget _sectionHeader(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 4),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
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
