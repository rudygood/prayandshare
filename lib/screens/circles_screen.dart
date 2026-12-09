import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/repositories.dart';
import '../theme/app_text.dart';

class CirclesScreen extends StatelessWidget {
  const CirclesScreen({super.key, required this.uid});

  final String uid;

  Future<String?> _askCircleName(BuildContext context) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Create Circle'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Circle name'),
            textCapitalization: TextCapitalization.words,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('CREATE'),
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

  Future<void> _onAddPressed(BuildContext context) async {
    final owned = await CircleRepository(FirebaseFirestore.instance).countOwnedCircles(uid);
    if (owned >= 3) {
      if (context.mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) {
            return AlertDialog(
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
        title: const Text('PrayAndShare: Prayer Circles', style: AppText.appBarTitle),
        backgroundColor: theme.colorScheme.tertiary,
        actions: [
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
                  Text('Tap the + to create or join a circle.', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            itemCount: circles.length,
            itemBuilder: (context, index) {
              final data = circles[index].data();
              final memberIds = (data['memberIds'] as List<dynamic>? ?? []);
              return Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  minVerticalPadding: 2,
                  title: Text(
                    data['name'] as String? ?? '',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${memberIds.length} Members',
                    style: TextStyle(fontSize: 12, color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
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
