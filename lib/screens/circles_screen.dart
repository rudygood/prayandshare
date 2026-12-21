import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/repositories.dart';
import '../widgets/app_header_title.dart';
import 'circle_detail_screen.dart';

class CirclesScreen extends StatelessWidget {
  const CirclesScreen({
    super.key,
    required this.uid,
    required this.authorName,
    required this.names,
    required this.photos,
    required this.email,
  });

  final String uid;
  final String authorName;
  final Map<String, String> names;
  final Map<String, String> photos;
  final String email;

  Future<String?> _askCircleName(
    BuildContext context, {
    String title = 'Create Circle',
    String action = 'CREATE',
    String initial = '',
  }) async {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          title: Text(title),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Circle name'),
            textCapitalization: TextCapitalization.words,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: Text(action),
            ),
          ],
        );
      },
    );
  }

  Future<void> _createCircle(BuildContext context, String name) async {
    try {
      await CircleRepository(FirebaseFirestore.instance).createCircle(uid, name);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Circle "$name" created.')),
        );
      }
    } catch (e) {
      final detail = e is FirebaseException ? e.code : e.toString();
      if (context.mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) {
            return AlertDialog(
              titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
              contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
              actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
              title: const Text('Could Not Create Circle'),
              content: Text('The circle could not be created: $detail'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
              ],
            );
          },
        );
      }
    }
  }

  Future<void> _renameCircle(
    BuildContext context,
    String circleId,
    String currentName,
  ) async {
    final name = await _askCircleName(
      context,
      title: 'Rename Circle',
      action: 'SAVE',
      initial: currentName,
    );
    if (name == null || name.isEmpty || name == currentName) return;
    try {
      await CircleRepository(FirebaseFirestore.instance)
          .renameCircle(circleId, name);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Circle renamed to "$name".')),
        );
      }
    } catch (e) {
      final detail = e is FirebaseException ? e.code : e.toString();
      if (context.mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) {
            return AlertDialog(
              titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
              contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
              actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
              title: const Text('Could Not Rename Circle'),
              content: Text('The circle could not be renamed: $detail'),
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
    }
  }

  Future<void> _onAddPressed(BuildContext context) async {
    int owned;
    try {
      owned = await CircleRepository(FirebaseFirestore.instance)
          .countOwnedCircles(uid);
    } catch (e) {
      final detail = e is FirebaseException ? e.code : e.toString();
      if (context.mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) {
            return AlertDialog(
              titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
              contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
              actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
              title: const Text('Could Not Create Circle'),
              content: Text('Your circles could not be checked: $detail'),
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
      return;
    }
    if (owned >= 3) {
      if (context.mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) {
            return AlertDialog(
              titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
              contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
              actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
              title: const Text('Circle Limit'),
              content: const Text('You can create up to 3 circles.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
              ],
            );
          },
        );
      }
      return;
    }
    final name = await _askCircleName(context);
    if (name == null || name.isEmpty) return;
    await _createCircle(context, name);
  }

  Future<void> _onJoinPressed(BuildContext context) async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          title: const Text('Join Circle'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter the invite code from your invitation. For your '
                'privacy, the code only works when you are signed in '
                'with the email address the invitation was sent to '
                '($email), and nobody outside the circle can see its '
                'prayer items.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Invite code',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('JOIN'),
            ),
          ],
        );
      },
    );
    if (code == null || code.isEmpty) return;
    try {
      final circleName = await CircleRepository(FirebaseFirestore.instance)
          .joinCircle(uid: uid, email: email, code: code);
      if (context.mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) {
            return AlertDialog(
              titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
              contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
              actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
              title: const Text('Welcome'),
              content: Text('You have joined "$circleName".'),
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
    } catch (e) {
      final detail = e is FirebaseException
          ? (e.code == 'permission-denied'
              ? 'That code was not found, or the invitation was issued '
                  'to a different email address.'
              : e.code)
          : e is StateError
              ? e.message
              : e.toString();
      if (context.mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) {
            return AlertDialog(
              titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
              contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
              actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
              title: const Text('Could Not Join Circle'),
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
    }
  }

  void _openCircle(BuildContext context, String circleId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CircleDetailScreen(
          uid: uid,
          authorName: authorName,
          names: names,
          photos: photos,
          circleId: circleId,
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
        leading: Padding(
          padding: const EdgeInsets.all(2),
          child: Image.asset('assets/icon/prayandshare_icon.png'),
        ),
        title: const AppHeaderTitle(tabLabel: 'Prayer Circles'),
        backgroundColor: theme.colorScheme.tertiary,
        actions: [
          IconButton(
            onPressed: () => _onJoinPressed(context),
            icon: const Icon(Icons.group_add, color: Colors.white, size: 28),
            tooltip: 'Join Circle',
          ),
          IconButton(
            onPressed: () => _onAddPressed(context),
            icon: const Icon(Icons.add_circle, color: Colors.white, size: 28),
            tooltip: 'Create Circle',
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: CircleRepository(FirebaseFirestore.instance).watchCircles(uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load circles: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }
          final circles = snapshot.data?.docs ?? [];
          if (circles.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'No Circles Yet',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black54),
                  ),
                  SizedBox(height: 8),
                  Text('Tap + to create a circle, or the people icon to join one.', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
            itemCount: circles.length,
            itemBuilder: (context, index) {
              final data = circles[index].data();
              final memberIds = (data['memberIds'] as List<dynamic>? ?? []);
              final adminIds = (data['adminIds'] as List<dynamic>? ?? []);
              final canRename =
                  data['ownerId'] == uid || adminIds.contains(uid);
              final circleName = data['name'] as String? ?? '';
              return Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  onTap: () => _openCircle(context, circles[index].id),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  minVerticalPadding: 6,
                  minTileHeight: 0,
                  visualDensity: VisualDensity.compact,
                  title: Text(
                    circleName,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Row(
                    children: [
                      Text(
                        '${memberIds.length} Members',
                        style: TextStyle(fontSize: 12, color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
                      ),
                      const Spacer(),
                      if (canRename)
                        IconButton(
                          tooltip: 'Rename circle',
                          icon: Icon(
                            Icons.edit,
                            size: 20,
                            color: theme.colorScheme.primary,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 36,
                            height: 28,
                          ),
                          style: IconButton.styleFrom(
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () => _renameCircle(
                            context,
                            circles[index].id,
                            circleName,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
