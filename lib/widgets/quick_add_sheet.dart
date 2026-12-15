import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/repositories.dart';

/// Quick entry from the home-screen long-press shortcut: title plus
/// an optional note, saved private and unscheduled. It appears in
/// My Items flagged "Not scheduled" until a schedule is set.
class QuickAddSheet extends StatefulWidget {
  const QuickAddSheet({super.key, required this.uid, required this.authorName});

  final String uid;
  final String authorName;

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (_titleController.text.trim().isEmpty) {
      setState(() => _error = 'Please enter an item title.');
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final noteError =
          await TopicRepository(FirebaseFirestore.instance).saveTopicWithSchedule(
        uid: widget.uid,
        authorName: widget.authorName,
        title: _titleController.text,
        circleId: null,
        times: const [],
        specificWeekDays: const [],
        startDate: null,
        endDate: null,
        eventDateTime: null,
        initialNote: _noteController.text,
      );
      if (!mounted) return;
      if (noteError != null) {
        setState(() {
          _isSaving = false;
          _error = 'Item saved, but the note could not be saved: $noteError';
        });
        return;
      }
      Navigator.pop(context);
    } on FirebaseException catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = 'Could not save: ${e.code}';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = 'Could not save. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 6,
        right: 6,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'New Prayer Item',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _titleController,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Item title',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _noteController,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Note (optional)',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 6),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _isSaving ? null : () => Navigator.pop(context),
                child: const Text('CANCEL'),
              ),
              const SizedBox(width: 6),
              ElevatedButton(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                ),
                child: Text(_isSaving ? 'Saving...' : 'SAVE'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
