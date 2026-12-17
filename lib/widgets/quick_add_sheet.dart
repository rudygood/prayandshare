import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/firestore_paths.dart';
import '../data/repositories.dart';
import '../models/day_part.dart';
import '../models/prayer_models.dart';
import '../utils/time_utils.dart';

/// Quick entry from the home-screen long-press shortcut: title plus
/// an optional note, saved private and unscheduled. It appears in
/// My Items flagged "Not scheduled" until a schedule is set.
class QuickAddSheet extends StatefulWidget {
  const QuickAddSheet({
    super.key,
    required this.uid,
    required this.authorName,
    this.shareMode = false,
    this.eventMode = false,
    this.autoSchedule = false,
    this.simpleMode = false,
    this.defaultDayPart = DayPart.morning,
    this.circles = const [],
    this.lastShareCircleId,
  });

  final String uid;
  final String authorName;
  final bool shareMode;
  final bool eventMode;
  final bool autoSchedule;
  final bool simpleMode;
  final DayPart defaultDayPart;
  final List<PrayerCircle> circles;
  final String? lastShareCircleId;

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();
  bool _isSaving = false;
  String? _error;
  String? _circleId;
  DateTime? _eventDateTime;

  @override
  void initState() {
    super.initState();
    if (widget.shareMode && widget.circles.isNotEmpty) {
      _circleId = widget.circles.any((c) => c.id == widget.lastShareCircleId)
          ? widget.lastShareCircleId
          : widget.circles.first.id;
    }
  }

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
    if (widget.shareMode && _circleId == null) {
      setState(() => _error = 'Join or create a circle before sharing.');
      return;
    }
    if (widget.eventMode && _eventDateTime == null) {
      setState(() => _error = 'Please pick the event date and time.');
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
        circleId: widget.shareMode ? _circleId : null,
        times: (!widget.eventMode &&
                widget.autoSchedule &&
                !widget.simpleMode)
            ? [TopicTime(part: widget.defaultDayPart)]
            : const [],
        specificWeekDays:
            (!widget.eventMode && widget.autoSchedule)
                ? const [1, 2, 3, 4, 5, 6, 7]
                : const [],
        startDate: null,
        endDate: null,
        eventDateTime: widget.eventMode ? _eventDateTime : null,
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
      if (widget.shareMode && _circleId != null) {
        // Remember the circle for the next quick share.
        await FirebaseFirestore.instance
            .collection(FirestorePaths.users)
            .doc(widget.uid)
            .update({'lastShareCircleId': _circleId});
      }
      if (!mounted) return;
      Navigator.pop(context, !widget.eventMode && !widget.autoSchedule);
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

  Future<void> _pickEvent() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _eventDateTime ?? now,
      firstDate: now,
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_eventDateTime ?? now),
      initialEntryMode: TimePickerEntryMode.input,
    );
    if (pickedTime == null) return;
    setState(() {
      _eventDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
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
          Text(
            widget.eventMode
                ? (widget.shareMode
                    ? 'Share Event Prayer'
                    : 'New Event Prayer')
                : (widget.shareMode
                    ? 'Share Prayer Item'
                    : 'New Prayer Item'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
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
          if (widget.eventMode) ...[
            const SizedBox(height: 6),
            const Text('Event Date & Time',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            InkWell(
              onTap: _pickEvent,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _eventDateTime == null
                      ? 'Tap to pick date and time'
                      : '${formatShortDate(_eventDateTime!)} '
                          '${formatClock(_eventDateTime!)} '
                          '${_eventDateTime!.timeZoneName}',
                ),
              ),
            ),
          ],
          if (widget.shareMode) ...[
            const SizedBox(height: 6),
            const Text('Circle',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            DropdownButtonFormField<String>(
              value: _circleId,
              isExpanded: true,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              items: [
                for (final circle in widget.circles)
                  DropdownMenuItem(value: circle.id, child: Text(circle.name)),
              ],
              onChanged: (value) => setState(() => _circleId = value),
            ),
          ],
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
