import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/firestore_paths.dart';
import '../data/repositories.dart';
import '../theme/app_text.dart';
import '../widgets/profile_avatar.dart';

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
  bool _photoBusy = false;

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
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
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

  Future<void> _changePhoto() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Choose from photos'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            ListTile(
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            ListTile(
              title: const Text('Remove photo'),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    setState(() => _photoBusy = true);
    try {
      final repo = ProfileRepository(FirebaseFirestore.instance);
      final ref = FirebaseStorage.instance
          .ref('profilePhotos/${widget.uid}');
      if (choice == 'remove') {
        try {
          await ref.delete();
        } catch (_) {}
        await repo.savePhotoUrl(widget.uid, null);
      } else {
        final picked = await ImagePicker().pickImage(
          source:
              choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
          maxWidth: 512,
          maxHeight: 512,
          imageQuality: 85,
        );
        if (picked == null) return;
        await ref.putFile(File(picked.path)).timeout(
          const Duration(seconds: 30),
        );
        final url = await ref.getDownloadURL();
        await repo.savePhotoUrl(widget.uid, url);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo updated')),
        );
      }
    } catch (e) {
      if (mounted) {
        final detail = e is FirebaseException ? e.code : e.toString();
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
            contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
            actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
            title: const Text('Photo Failed'),
            content: Text('Could not update your profile photo: $detail'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _photoBusy = false);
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
            Center(
              child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection(FirestorePaths.publicProfiles)
                    .doc(widget.uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  final photoUrl =
                      snapshot.data?.data()?['photoUrl'] as String?;
                  return Column(
                    children: [
                      InkWell(
                        onTap: _photoBusy ? null : _changePhoto,
                        customBorder: const CircleBorder(),
                        child: ProfileAvatar(
                          name: _nameController.text.isEmpty
                              ? widget.displayName
                              : _nameController.text,
                          photoUrl: photoUrl,
                          radius: 48,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _photoBusy ? null : _changePhoto,
                        child: Text(_photoBusy
                            ? 'Updating photo...'
                            : 'Change photo'),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'ACCOUNT EMAIL',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1.1),
            ),
            const SizedBox(height: 8),
            Text(widget.email.isEmpty ? 'Anonymous User' : widget.email, style: AppText.email),
            const SizedBox(height: 24),
            const Text(
              'DISPLAY NAME',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1.1),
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
