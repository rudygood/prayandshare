import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/repositories.dart';
import '../models/day_part.dart';
import '../models/prayer_models.dart';

class TopicFormScreen extends StatefulWidget {
  const TopicFormScreen({super.key, required this.uid, required this.authorName});

  final String uid;
  final String authorName;

  @override
  State<TopicFormScreen> createState() => _TopicFormScreenState();
}

class _TopicFormScreenState extends State<TopicFormScreen> {
  final _titleController = TextEditingController();
  RecurrenceType _recurrence = RecurrenceType.everyday;
  DayPart _part = DayPart.morning;
  TimeOfDay _specificTime = const TimeOfDay(hour: 12, minute: 0);
  final Set<int> _weekDays = {};
  bool _busy = false;
  String? _error;

  static const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_titleController.text.trim().isEmpty) {
      setState(() => _error = 'Enter a prayer topic.');
      return;
    }
    if (_recurrence == RecurrenceType.specificDays && _weekDays.isEmpty) {
      setState(() => _error = 'Choose at least one day.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final time = _part == DayPart.specific
          ? TopicTime(part: _part, specificTime: _specificTime)
          : TopicTime(part: _part);
      await TopicRepository(FirebaseFirestore.instance).createTopicWithSchedule(
        uid: widget.uid,
        authorName: widget.authorName,
        title: _titleController.text,
        times: [time],
        recurrenceType: _recurrence,
        specificWeekDays: _weekDays.toList()..sort(),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      setState(() => _error = 'Could not save. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add topic')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Prayer topic'),
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<RecurrenceType>(
            value: _recurrence,
            decoration: const InputDecoration(labelText: 'Repeat'),
            items: const [
              DropdownMenuItem(
                value: RecurrenceType.everyday,
                child: Text('Every day'),
              ),
              DropdownMenuItem(
                value: RecurrenceType.everyOtherDay,
                child: Text('Every other day'),
              ),
              DropdownMenuItem(
                value: RecurrenceType.specificDays,
                child: Text('Specific days'),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _recurrence = value);
            },
          ),
          if (_recurrence == RecurrenceType.specificDays) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < 7; i++)
                  FilterChip(
                    label: Text(_dayLabels[i]),
                    selected: _weekDays.contains(i + 1),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _weekDays.add(i + 1);
                        } else {
                          _weekDays.remove(i + 1);
                        }
                      });
                    },
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          DropdownButtonFormField<DayPart>(
            value: _part,
            decoration: const InputDecoration(labelText: 'Time of day'),
            items: const [
              DropdownMenuItem(value: DayPart.morning, child: Text('Morning')),
              DropdownMenuItem(value: DayPart.midday, child: Text('Midday')),
              DropdownMenuItem(value: DayPart.evening, child: Text('Evening')),
              DropdownMenuItem(value: DayPart.night, child: Text('Night')),
              DropdownMenuItem(
                value: DayPart.specific,
                child: Text('Specific time'),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _part = value);
            },
          ),
          if (_part == DayPart.specific) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: _specificTime,
                );
                if (picked != null) setState(() => _specificTime = picked);
              },
              child: Text('Time: ${formatTimeOfDay(_specificTime)}'),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: const Text('Save topic'),
          ),
        ],
      ),
    );
  }
}
