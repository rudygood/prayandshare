import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/firestore_paths.dart';
import '../data/repositories.dart';
import '../models/day_part.dart';
import '../models/prayer_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/brace_highlight.dart';
import '../utils/time_utils.dart';

class TopicDetailScreen extends StatefulWidget {
  const TopicDetailScreen({
    super.key,
    required this.uid,
    required this.authorName,
    this.names = const {},
    this.topic,
    this.schedule,
    this.startInEditMode = false,
    this.circles = const [],
    this.dayPartTimes = defaultDayPartTimes,
    this.defaultDayPart = DayPart.morning,
    this.simpleMode = false,
    this.recencyThresholdHours = 48,
    this.commentFontSize = 16,
    this.titleFontSize = 17,
  });

  final String uid;
  final String authorName;

  /// Live display names by uid, from public profiles.
  final Map<String, String> names;
  final PrayerTopic? topic;
  final PrayerSchedule? schedule;
  final bool startInEditMode;
  final List<PrayerCircle> circles;
  final Map<DayPart, TimeOfDay> dayPartTimes;

  /// Filled in when the first schedule day is chosen and no prayer
  /// time is set yet. From the Default Prayer Time setting.
  final DayPart defaultDayPart;

  /// Schedule by day only: no prayer-time slots are shown or required.
  final bool simpleMode;
  final int recencyThresholdHours;
  final double commentFontSize;

  /// Item-title size on the notes screen, matched to the card the
  /// notes were opened from (Daily 16, Prayer Items 17).
  final double titleFontSize;

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  List<int> _specificWeekDays = [];
  List<TopicTime?> _timeSlots = [null, null, null];
  bool _isEditing = false;
  String? _selectedCircleId;
  DateTime? _startDate;
  DateTime? _endDate;
  DateTime? _eventDateTime;
  int _eventDaysBefore = 0;
  int _eventDaysAfter = 0;
  bool _isDirty = false;
  String? _revealedNoteId;
  bool _isSaving = false;

  bool get _isNew => widget.topic == null;
  bool get _isOwner => _isNew || widget.topic!.ownerId == widget.uid;
  bool get _isAdopting => widget.topic != null && !_isOwner && widget.schedule == null;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.startInEditMode || _isNew;
    if (widget.topic != null) {
      _titleController.text = widget.topic!.title;
      _selectedCircleId = widget.topic!.circleId;
      _eventDateTime = widget.topic!.eventDateTime ?? widget.schedule?.eventDateTime;
      // Before/after counts are part of the occasion: an adopter
      // inherits the author's, then may adjust their own schedule.
      _eventDaysBefore =
          widget.schedule?.eventDaysBefore ?? widget.topic!.eventDaysBefore;
      _eventDaysAfter =
          widget.schedule?.eventDaysAfter ?? widget.topic!.eventDaysAfter;
    }
    // A new item starts with no days and no time, so it can be saved
    // unscheduled as-is. Choosing the first day fills in the default
    // prayer time (see _applyDefaultTimeIfNeeded). In Simple mode a
    // new item starts with every day set, matching the daily-list
    // way of thinking; Clear All leaves it unscheduled.
    final schedule = widget.schedule;
    if (schedule != null) {
      _specificWeekDays = List.from(schedule.specificWeekDays);
      _startDate = schedule.startDate;
      _endDate = schedule.endDate;
      for (var i = 0; i < schedule.times.length && i < 3; i++) {
        _timeSlots[i] = schedule.times[i];
      }
    }
    if (_isNew && widget.simpleMode) {
      _specificWeekDays = [1, 2, 3, 4, 5, 6, 7];
    }
    if (_isAdopting && _eventDateTime == null) {
      _specificWeekDays = [1, 2, 3, 4, 5, 6, 7];
      if (!widget.simpleMode) {
        _timeSlots[0] = widget.topic!.recommendedTime ??
            TopicTime(part: widget.defaultDayPart);
      }
    }
    _titleController.addListener(() => _isDirty = true);
    _descriptionController.addListener(() => _isDirty = true);
    _isDirty = false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          title: const Text('Discard Changes?'),
          content: const Text('You have unsaved changes. Are you sure you want to discard them?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('KEEP EDITING'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('DISCARD', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
    return discard ?? false;
  }

  /// When a schedule day is chosen and no prayer time is set yet,
  /// fill in the user's default prayer time.
  void _applyDefaultTimeIfNeeded() {
    if (widget.simpleMode) return;
    if (_timeSlots.every((slot) => slot == null)) {
      _timeSlots[0] = TopicTime(part: widget.defaultDayPart);
    }
  }

  Future<void> _saveTopic() async {
    if (_isSaving) return;
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an item title.')),
      );
      return;
    }
    if (_selectedCircleId != null && widget.circles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must join or create a circle first to share.')),
      );
      return;
    }
    final filteredTimes = _timeSlots.whereType<TopicTime>().toList();
    // An item may be saved unscheduled: no days, no times, no event.
    // It shows in My Items flagged "Not scheduled" and produces no
    // Daily entries until a schedule is set. A partial schedule
    // (days without times, or times without days) is still an error,
    // and adopting a shared item still requires a schedule.
    final isUnscheduled =
        filteredTimes.isEmpty && _specificWeekDays.isEmpty && _eventDateTime == null;
    if (isUnscheduled && _isAdopting) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(widget.simpleMode
                ? 'Choose schedule days to adopt.'
                : 'Choose schedule days and a prayer time to adopt.')),
      );
      return;
    }
    // In simple mode days alone are a complete schedule.
    if (!widget.simpleMode &&
        !isUnscheduled &&
        filteredTimes.isEmpty &&
        _eventDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please set at least one prayer time or an event date.')),
      );
      return;
    }
    if (!isUnscheduled && _specificWeekDays.isEmpty && _eventDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose at least one schedule day.')),
      );
      return;
    }
    // Event before/after rides the existing structure: all days
    // set, date range spanning the window, no prayer times. The
    // numbers simply set those values.
    final hasSurround = _eventDateTime != null &&
        (_eventDaysBefore > 0 || _eventDaysAfter > 0);
    final eventDay = _eventDateTime == null
        ? null
        : DateTime(
            _eventDateTime!.year, _eventDateTime!.month, _eventDateTime!.day);
    final saveTimes = hasSurround ? <TopicTime>[] : filteredTimes;
    final saveDays =
        hasSurround ? [1, 2, 3, 4, 5, 6, 7] : _specificWeekDays;
    final saveStart = hasSurround
        ? eventDay!.subtract(Duration(days: _eventDaysBefore))
        : _startDate;
    final saveEnd = hasSurround
        ? eventDay!.add(Duration(days: _eventDaysAfter))
        : _endDate;
    if (!_isNew && _isOwner && _selectedCircleId != widget.topic!.circleId) {
      final home = widget.topic!.origCircleId;
      if (home != null && _selectedCircleId != null && _selectedCircleId != home) {
        await _showCannotMove(home);
        setState(() => _selectedCircleId = widget.topic!.circleId);
        return;
      }
      final confirmed = await _confirmSharingChange();
      if (!confirmed) {
        setState(() => _selectedCircleId = widget.topic!.circleId);
        return;
      }
    }
    setState(() => _isSaving = true);
    if (_isAdopting) {
      try {
        await ScheduleRepository(FirebaseFirestore.instance).saveScheduleForTopic(
          uid: widget.uid,
          topicId: widget.topic!.id,
          circleId: widget.topic!.circleId,
          times: saveTimes,
          specificWeekDays: saveDays,
          startDate: saveStart,
          endDate: saveEnd,
          eventDateTime: _eventDateTime,
          eventDaysBefore: _eventDaysBefore,
          eventDaysAfter: _eventDaysAfter,
        );
        _isDirty = false;
        if (mounted) Navigator.pop(context);
      } on FirebaseException catch (e) {
        if (mounted) await _showSaveError('Could not save: ${e.code}');
      } catch (_) {
        if (mounted) await _showSaveError('Could not save. Please try again.');
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }
    try {
      final noteError = await TopicRepository(FirebaseFirestore.instance).saveTopicWithSchedule(
        uid: widget.uid,
        authorName: widget.authorName,
        title: _titleController.text,
        circleId: _selectedCircleId,
        origCircleId: widget.topic?.origCircleId,
        circleName: _selectedCircleId == null
            ? null
            : widget.circles
                .where((c) => c.id == _selectedCircleId)
                .map((c) => c.name)
                .firstOrNull,
        times: saveTimes,
        specificWeekDays: saveDays,
        startDate: saveStart,
        endDate: saveEnd,
        eventDateTime: _eventDateTime,
        eventDaysBefore: _eventDaysBefore,
        eventDaysAfter: _eventDaysAfter,
        topicId: widget.topic?.id,
        scheduleId: widget.schedule?.id,
        initialNote: _descriptionController.text,
      );
      _isDirty = false;
      if (noteError != null && mounted) {
        await _showSaveError('Item saved, but the note could not be saved: $noteError');
      }
      if (mounted) Navigator.pop(context);
    } on FirebaseException catch (e) {
      if (mounted) await _showSaveError('Could not save: ${e.code}');
    } catch (_) {
      if (mounted) await _showSaveError('Could not save. Please try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  List<PrayerCircle> _shareableCircles() {
    final orig = widget.topic?.origCircleId;
    if (orig == null) return widget.circles;
    return widget.circles.where((circle) => circle.id == orig).toList();
  }

  String _circleName(String? circleId) {
    if (circleId == null) return 'Private';
    return widget.circles.where((c) => c.id == circleId).map((c) => c.name).firstOrNull ??
        'the circle';
  }

  /// Sharing changes on an existing item are consequential, so the
  /// impact is explained and the owner confirms before saving.
  Future<bool> _confirmSharingChange() async {
    final from = widget.topic!.circleId;
    final to = _selectedCircleId;
    final String title;
    final String body;
    final String confirmLabel;
    if (from == null && to != null) {
      title = 'Share This Item?';
      body =
          'Members of ${_circleName(to)} will be able to see this item, '
          'adopt it into their own prayer schedule, and see any notes you '
          'mark as shared. Your existing notes stay private.';
      confirmLabel = 'SHARE';
    } else if (from != null && to == null) {
      title = 'Make This Item Private?';
      final adopted = widget.topic!.origCircleId != null;
      body = adopted
          ? 'Members of ${_circleName(from)} will immediately lose access '
              'to this item and its shared notes. Anyone who adopted it '
              'will no longer see it in their schedule. Nothing is '
              'deleted: their schedules and notes are kept, and sharing '
              'it with ${_circleName(from)} again later restores their '
              'access.'
          : 'Members of ${_circleName(from)} will immediately lose access '
              'to this item and its shared notes. Nobody has adopted it, '
              'so no one\'s schedule is affected. Nothing is deleted.';
      confirmLabel = 'MAKE PRIVATE';
    } else {
      title = 'Move This Item?';
      body =
          'Members of ${_circleName(from)} will immediately lose access to '
          'this item and its shared notes, and anyone there who adopted it '
          'will no longer see it in their schedule. Members of '
          '${_circleName(to)} will gain access and will see its shared notes.';
      confirmLabel = 'MOVE';
    }
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          title: Text(title),
          scrollable: true,
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  Future<void> _showCannotMove(String origCircleId) {
    return showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          title: const Text('Cannot Move This Item'),
          content: Text(
            'This item was adopted by members of ${_circleName(origCircleId)}, '
            'so it cannot be shared with a different circle. It can be made '
            'private, and later shared with ${_circleName(origCircleId)} again.',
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
  }

  Future<void> _showSaveError(String message) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          title: const Text('Save Failed'),
          content: Text(message),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
          ],
        );
      },
    );
  }

  Future<void> _pickTimeSlot(int index) async {
    final result = await showDialog<TopicTime>(
      context: context,
      builder: (context) {
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          title: const Text('Select Prayer Time'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final part in DayPart.values.where((p) => p != DayPart.specific))
                ListTile(
                  onTap: () => Navigator.pop(context, TopicTime(part: part)),
                  title: Text(part.label),
                  trailing: Text(
                    formatTimeOfDay(widget.dayPartTimes[part] ?? defaultDayPartTimes[part]!),
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                  ),
                  dense: true,
                ),
              const Divider(),
              ListTile(
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.now(),
                  );
                  if (time != null && context.mounted) {
                    Navigator.pop(context, TopicTime(part: DayPart.specific, specificTime: time));
                  }
                },
                title: const Text(
                  'Pick Specific Time...',
                  style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
                ),
                dense: true,
              ),
            ],
          ),
        );
      },
    );
    if (result != null) {
      setState(() {
        _timeSlots[index] = result;
        _isDirty = true;
      });
    }
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          scrollable: true,
          title: const Text('Delete Permanently?'),
          content: const Text(
            'This will permanently delete this prayer topic and all its history. This action cannot be undone.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('CANCEL')),
            TextButton(
              onPressed: () async {
                bool blocked = false;
                bool checkFailed = false;
                try {
                  blocked = await TopicRepository(FirebaseFirestore.instance)
                      .hasActiveAdopters(widget.topic!.id);
                } catch (_) {
                  checkFailed = true;
                }
                if (!context.mounted) return;
                Navigator.pop(dialogContext);
                if (checkFailed) {
                  await showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) {
                      return AlertDialog(
                        titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
                        contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
                        actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                        title: const Text('Could Not Delete'),
                        content: const Text(
                          'Could not check whether other members are praying for this item. Please try again.',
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
                  return;
                }
                if (blocked) {
                  await showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) {
                      return AlertDialog(
                        titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
                        contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
                        actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                        title: const Text('Cannot Delete'),
                        content: Text(
                          'Other members are praying for "${widget.topic!.title}", so it cannot be deleted.',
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
                  return;
                }
                await TopicRepository(
                  FirebaseFirestore.instance,
                ).deleteTopicWithSchedules(widget.topic!.id, widget.uid);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('DELETE', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showNoteDialog([TopicNote? noteToEdit]) async {
    final item = widget.topic!;
    final textController = TextEditingController(text: noteToEdit?.text ?? '');
    // One stable ID for this dialog: if a save times out after the
    // write actually landed, tapping Save again rewrites the same
    // note instead of creating a duplicate.
    final noteId = noteToEdit?.id ??
        FirebaseFirestore.instance.collection(FirestorePaths.notes(item.id)).doc().id;
    var isPrivate = noteToEdit?.isPrivate ?? true;
    var isSaving = false;
    String? saveError;
    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) {
          return StatefulBuilder(
            builder: (context, setSheetState) {
              final mediaQuery = MediaQuery.of(context);
              final keyboardInset = mediaQuery.viewInsets.bottom;
              final textMaxHeight = (mediaQuery.size.height -
                      keyboardInset -
                      mediaQuery.padding.top -
                      300)
                  .clamp(84.0, 180.0);

              Future<void> save() async {
                if (isSaving) return;
                if (textController.text.trim().isEmpty) {
                  setSheetState(() => saveError = 'Enter a note before saving.');
                  return;
                }
                setSheetState(() {
                  isSaving = true;
                  saveError = null;
                });
                try {
                  await NoteRepository(FirebaseFirestore.instance)
                      .saveNote(
                        topicId: item.id,
                        uid: widget.uid,
                        authorName: widget.authorName,
                        text: textController.text,
                        isPrivate: isPrivate,
                        noteId: noteId,
                        isNewNote: noteToEdit == null,
                      )
                      .timeout(const Duration(seconds: 15));
                  if (context.mounted) Navigator.pop(context);
                } on TimeoutException {
                  if (context.mounted) {
                    setSheetState(() {
                      isSaving = false;
                      saveError =
                          'Save did not finish. Check your connection and tap Save again.';
                    });
                  }
                } on FirebaseException catch (e) {
                  if (context.mounted) {
                    setSheetState(() {
                      isSaving = false;
                      saveError = 'Could not save: ${e.code}';
                    });
                  }
                } catch (_) {
                  if (context.mounted) {
                    setSheetState(() {
                      isSaving = false;
                      saveError = 'Could not save. Please try again.';
                    });
                  }
                }
              }

              return Padding(
                padding: EdgeInsets.only(bottom: keyboardInset),
                child: Container(
                  constraints: BoxConstraints(
                    maxHeight: mediaQuery.size.height -
                        keyboardInset -
                        mediaQuery.padding.top -
                        12,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          noteToEdit == null ? 'Add Note/Update' : 'Edit Note/Update',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _visibilityOption(
                              label: 'Private',
                              isActive: isPrivate,
                              onTap: isSaving
                                  ? null
                                  : () => setSheetState(() => isPrivate = true),
                            ),
                            const SizedBox(width: 8),
                            _visibilityOption(
                              label: 'Shared',
                              isActive: !isPrivate,
                              isDisabled: item.circleId == null,
                              onTap: isSaving || item.circleId == null
                                  ? null
                                  : () => setSheetState(() => isPrivate = false),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: textMaxHeight),
                          child: TextField(
                            controller: textController,
                            autofocus: true,
                            enabled: !isSaving,
                            minLines: 3,
                            maxLines: 5,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText: 'Write a note or update...',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (_) {
                              if (saveError != null) {
                                setSheetState(() => saveError = null);
                              }
                            },
                          ),
                        ),
                        if (saveError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              saveError!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: isSaving ? null : () => Navigator.pop(context),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: isSaving ? null : save,
                              child: isSaving
                                  ? const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        ),
                                        SizedBox(width: 8),
                                        Text('Saving...'),
                                      ],
                                    )
                                  : const Text('Save'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      // The sheet's exit animation still has the TextField in the
      // tree after the future completes; disposing the controller
      // immediately trips a framework assertion (_dependents.isEmpty),
      // seen when dragging the keyboard down. Let the animation finish.
      Future<void>.delayed(const Duration(milliseconds: 400), () {
        textController.dispose();
      });
    }
  }

  Widget _visibilityOption({
    required String label,
    required bool isActive,
    required VoidCallback? onTap,
    bool isDisabled = false,
  }) {
    final theme = Theme.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? theme.colorScheme.primary : Colors.grey.shade300,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? theme.colorScheme.primary : Colors.grey.shade300,
              width: isActive ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: isDisabled
                      ? Colors.grey.shade400
                      : (isActive ? Colors.white : Colors.black87),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_isDirty || !_isEditing,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final discard = await _onWillPop();
        if (discard && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: theme.brightness == Brightness.dark ? Colors.black : Colors.grey.shade50,
        appBar: AppBar(
          titleSpacing: 0,
          backgroundColor: theme.colorScheme.tertiary,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Row(
            children: [
              const SizedBox(width: 4),
              Text(
                _isNew
                    ? 'New Prayer Item'
                    : (_isAdopting
                          ? 'Adopt Item'
                          : (_isEditing ? 'Edit Prayer Item' : 'Notes & Updates')),
                style: AppText.appBarTitle,
              ),
            ],
          ),
          actions: [
            if (_isEditing)
              _isSaving
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      onPressed: _saveTopic,
                      icon: const Icon(Icons.check_circle, color: Colors.white, size: 28),
                    ),
            if (!_isEditing && !_isNew)
              IconButton(
                onPressed: () => _showNoteDialog(),
                icon: const Icon(Icons.add_circle, color: Colors.white, size: 28),
                tooltip: 'Add Note',
              ),
          ],
        ),
        body: _isEditing ? _buildEditMode(theme) : _buildHistoryMode(theme),
      ),
    );
  }

  Widget _buildHistoryMode(ThemeData theme) {
    final item = widget.topic!;
    final db = FirebaseFirestore.instance;
    final circleName = item.circleId == null
        ? null
        : widget.circles
              .where((c) => c.id == item.circleId)
              .map((c) => c.name)
              .firstOrNull;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 0),
          color: theme.scaffoldBackgroundColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      style: TextStyle(fontSize: widget.titleFontSize, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (!item.isActive)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'PAUSED',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF424242)),
                      ),
                    ),
                ],
              ),
              Text(
                item.circleId == null ? 'Private' : 'Circle: ${circleName ?? 'Unknown'}',
                style: TextStyle(
                  fontSize: 14,
                  color: item.circleId == null ? Colors.black87 : theme.colorScheme.primary,
                  fontWeight: item.circleId == null ? FontWeight.w600 : FontWeight.w900,
                ),
              ),
              const Divider(height: 8),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: TopicRepository(db).watchSharedNotes(item.id),
            builder: (context, sharedSnapshot) {
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: TopicRepository(db).watchOwnPrivateNotes(item.id, widget.uid),
                builder: (context, privateSnapshot) {
                  if (sharedSnapshot.hasError || privateSnapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Center(
                        child: Text(
                          'Could not load notes: '
                          '${sharedSnapshot.error ?? privateSnapshot.error}',
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  final notes = [
                    ...(sharedSnapshot.data?.docs ?? []).map(noteFromDoc),
                    ...(privateSnapshot.data?.docs ?? []).map(noteFromDoc),
                  ]..sort((a, b) => (a.createdAt ?? DateTime(0)).compareTo(b.createdAt ?? DateTime(0)));
                  if (notes.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.only(top: 24),
                      child: Center(child: Text('No notes yet.', style: TextStyle(color: Colors.grey))),
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    children: [for (final note in notes) _noteCard(note)],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDeleteNote(TopicNote note) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          title: const Text('Delete Note?'),
          content: const Text('This note will be permanently deleted.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('DELETE', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
    if (ok != true) return;
    setState(() => _revealedNoteId = null);
    try {
      await NoteRepository(FirebaseFirestore.instance)
          .deleteNote(widget.topic!.id, note.id);
    } catch (_) {
      if (mounted) await _showSaveError('Could not delete the note.');
    }
  }

  Widget _noteCard(TopicNote note) {
    final mine = note.authorId == widget.uid;
    final author = resolveAuthorName(
      authorId: note.authorId,
      uid: widget.uid,
      names: widget.names,
      origStamp: note.origAuthorName,
    );
    final stamp = note.modifiedAt ?? note.createdAt;
    final recent = stamp != null &&
        isRecent(stamp, windowHours: widget.recencyThresholdHours);
    final revealed = _revealedNoteId == note.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ClipRect(
            child: Stack(
              children: [
                if (mine)
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    width: 56,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        tooltip: 'Delete note',
                        icon: const Icon(Icons.delete, color: Colors.red, size: 24),
                        onPressed: () => _confirmDeleteNote(note),
                      ),
                    ),
                  ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  transform: Matrix4.translationValues(
                      revealed ? -56 : 0, 0, 0),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: mine
                        ? (details) {
                            // Distance-based, not velocity: a slow
                            // Android drag may end with low velocity.
                            if (details.delta.dx < -6 && !revealed) {
                              setState(() => _revealedNoteId = note.id);
                            } else if (details.delta.dx > 6 && revealed) {
                              setState(() => _revealedNoteId = null);
                            }
                          }
                        : null,
                    child: Card(
                      margin: EdgeInsets.zero,
                      child: SizedBox(
                        width: double.infinity,
                        child: Stack(
                        children: [
                          Positioned(
                            left: 0,
                            top: 0,
                            bottom: 0,
                            width: 32,
                            child: BraceHighlight(
                              color: recent
                                  ? AppColors.recent
                                  : AppColors.brand,
                              wrapWidth: 8,
                            ),
                          ),
                          InkWell(
                            onTap: mine ? () => _showNoteDialog(note) : null,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 6, 36, 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(note.text,
                                      style: TextStyle(
                                          fontSize: widget.commentFontSize)),
                                  Text(
                                    '${note.isPrivate ? 'Private' : 'Shared'} • $author'
                                    '${stamp == null ? '' : ' • ${formatAbbreviatedAge(stamp)}'}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      height: 1.0,
                                      color: Colors.grey.shade900,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (mine)
                            Positioned(
                              right: 0,
                              top: 0,
                              bottom: 0,
                              child: Center(
                                child: InkWell(
                                  onTap: () => setState(() =>
                                      _revealedNoteId =
                                          revealed ? null : note.id),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.withValues(alpha: 0.25),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      revealed
                                          ? Icons.chevron_right
                                          : Icons.chevron_left,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEditMode(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      children: [
        const SizedBox(height: 6),
        _sectionFrame(
          label: 'Item Title',
          child: TextField(
            controller: _titleController,
            enabled: _isOwner,
            maxLines: 1,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Prayer item ...',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
        ),
        const SizedBox(height: 6),
        if (_isNew) ...[
          _sectionFrame(
            label: 'Initial Note/Update',
            child: TextField(
              controller: _descriptionController,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Prayer item details...',
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ),
          const SizedBox(height: 6),
        ],
        const SizedBox(height: 6),
        const Row(
          children: [
            Expanded(child: Divider()),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('SCHEDULING INFORMATION', style: AppText.sectionLabel),
            ),
            Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 6),
        _sectionFrame(label: 'Event Prayer (optional)', child: _eventPicker()),
        if (_eventDateTime != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: _eventDaysDropdown('Days before', true)),
              const SizedBox(width: 6),
              Expanded(child: _eventDaysDropdown('Days after', false)),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Also pray on the days before and after the event. '
              'Those days appear in Daily Prayers at no set time.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
        const SizedBox(height: 6),
        _sectionFrame(
          label: 'Schedule Days',
          headerAction: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () => setState(() {
                  _specificWeekDays = [1, 2, 3, 4, 5, 6, 7];
                  _applyDefaultTimeIfNeeded();
                  _isDirty = true;
                }),
                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6), minimumSize: const Size(44, 28)),
                child: const Text('Set All', style: TextStyle(fontSize: 13)),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text('|', style: TextStyle(color: Colors.grey, fontSize: 10)),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _specificWeekDays = [];
                  _isDirty = true;
                }),
                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6), minimumSize: const Size(44, 28)),
                child: const Text('Clear All', style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
          child: Row(
            children: [7, 1, 2, 3, 4, 5, 6].map((day) {
              final isSelected = _specificWeekDays.contains(day);
              final label = {7: 'S', 1: 'M', 2: 'T', 3: 'W', 4: 'T', 5: 'F', 6: 'S'}[day]!;
              final dark = Theme.of(context).brightness == Brightness.dark;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: day == 6 ? 0 : 6),
                  child: InkWell(
                    onTap: () => setState(() {
                      if (isSelected) {
                        _specificWeekDays.remove(day);
                      } else {
                        _specificWeekDays.add(day);
                        _applyDefaultTimeIfNeeded();
                      }
                      _isDirty = true;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.brand
                            : (dark ? Colors.grey.shade800 : Colors.grey.shade200),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? Colors.white
                              : (dark ? Colors.white70 : Colors.black54),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 6),
        _sectionFrame(label: 'Date Range (optional)', child: _dateRangePicker()),
        const SizedBox(height: 6),
        if (!widget.simpleMode && _isAdopting && widget.topic!.recommendedTime != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: InkWell(
              onTap: () => setState(() {
                _timeSlots[0] = widget.topic!.recommendedTime;
                _isDirty = true;
              }),
              child: Text(
                'Suggested: ${widget.topic!.recommendedTime!.label} (your ${formatTimeOfDay(widget.topic!.recommendedTime!.effectiveTime(widget.dayPartTimes))}) — tap to use',
                style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        if (!widget.simpleMode)
          _sectionFrame(
          label: 'Daily Prayer Times',
          child: Row(
            children: [0, 1, 2].map((index) {
              final slot = _timeSlots[index];
              return Expanded(
                child: Container(
                  height: 36,
                  margin: EdgeInsets.only(right: index == 2 ? 0 : 8),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickTimeSlot(index),
                          child: Text(
                            slot?.label ?? 'Set',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: slot == null ? Colors.grey : Colors.black87,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      if (slot != null)
                        InkWell(
                          onTap: () => setState(() {
                            _timeSlots[index] = null;
                            _isDirty = true;
                          }),
                          child: const Icon(Icons.close, size: 12, color: Colors.grey),
                        ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          ),
        if (!_isAdopting)
          _sectionFrame(
            label: 'Circle',
            child: DropdownButtonFormField<String?>(
              value: _selectedCircleId,
              isExpanded: true,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('None (Private)'),
                ),
                for (final circle in _shareableCircles())
                  DropdownMenuItem<String?>(
                    value: circle.id,
                    child: Text(
                      circle.name,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() {
                _selectedCircleId = value;
                _isDirty = true;
              }),
            ),
          ),
        const SizedBox(height: 6),
        if (_isOwner && !_isNew)
          Center(
            child: TextButton(
              onPressed: _showDeleteConfirmation,
              child: const Text('Delete Item & Schedule', style: TextStyle(color: Colors.red)),
            ),
          ),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _eventPicker() {
    return InkWell(
      onTap: () async {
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
          _applyEventSurroundRange();
          _isDirty = true;
        });
      },
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: _eventDateTime != null ? Colors.green.withValues(alpha: 0.05) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _eventDateTime != null ? Colors.green : Colors.grey.shade400),
        ),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            const Icon(Icons.event, size: 14, color: Colors.grey),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                _eventDateTime == null
                    ? 'Set event date & time'
                    : '${formatShortDate(_eventDateTime!)} ${formatClock(_eventDateTime!)} ${_eventDateTime!.timeZoneName}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: _eventDateTime == null ? Colors.grey.shade500 : Colors.black87,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (_eventDateTime != null)
              InkWell(
                onTap: () => setState(() {
                  _eventDateTime = null;
                  _eventDaysBefore = 0;
                  _eventDaysAfter = 0;
                  _isDirty = true;
                }),
                child: const Icon(Icons.close, size: 14, color: Colors.grey),
              ),
          ],
        ),
      ),
    );
  }

  /// Fill the Date Range fields from the event window as soon as
  /// the before/after days are chosen, so what will be saved is
  /// visible on the form. Clearing both counts clears the range.
  void _applyEventSurroundRange() {
    if (_eventDateTime == null) return;
    if (_eventDaysBefore == 0 && _eventDaysAfter == 0) {
      _startDate = null;
      _endDate = null;
      return;
    }
    final eventDay = DateTime(
        _eventDateTime!.year, _eventDateTime!.month, _eventDateTime!.day);
    _startDate = eventDay.subtract(Duration(days: _eventDaysBefore));
    _endDate = eventDay.add(Duration(days: _eventDaysAfter));
  }

  Widget _eventDaysDropdown(String label, bool isBefore) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: AppText.sectionLabel),
        const SizedBox(height: 4),
        DropdownButtonFormField<int>(
          value: isBefore ? _eventDaysBefore : _eventDaysAfter,
          isExpanded: true,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            isDense: true,
            contentPadding:
                EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          items: [
            for (var days = 0; days <= 7; days++)
              DropdownMenuItem<int>(
                value: days,
                child: Text('$days', style: const TextStyle(fontSize: 14)),
              ),
          ],
          onChanged: (value) => setState(() {
            if (isBefore) {
              _eventDaysBefore = value ?? 0;
            } else {
              _eventDaysAfter = value ?? 0;
            }
            _applyEventSurroundRange();
            _isDirty = true;
          }),
        ),
      ],
    );
  }

  Widget _dateRangePicker() {
    final isRangeActive = _startDate != null || _endDate != null;
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: isRangeActive ? Colors.green.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isRangeActive ? Colors.green : Colors.grey.shade300, width: 1.2),
      ),
      child: Row(
        children: [
          const SizedBox(width: 6),
          Expanded(
            child: InkWell(
              onTap: () async {
                final now = DateTime.now();
                final initial = _startDate ?? now;
                final picked = await showDatePicker(
                  context: context,
                  initialDate: initial.isBefore(now) ? now : initial,
                  firstDate: now,
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() {
                    _startDate = picked;
                    _endDate ??= picked;
                    _isDirty = true;
                  });
                }
              },
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                _startDate == null ? 'now' : formatNumericDate(_startDate!),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _startDate == null ? Colors.grey : Colors.black87,
                ),
                maxLines: 1,
                softWrap: false,
                ),
              ),
            ),
          ),
          if (_startDate != null)
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: const Size(28, 28),
                maximumSize: const Size(28, 28),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.close, size: 14, color: Colors.grey),
              onPressed: () => setState(() {
                _startDate = null;
                _isDirty = true;
              }),
            ),
          Container(width: 1, color: Colors.grey.shade300, margin: const EdgeInsets.symmetric(vertical: 8)),
          Expanded(
            child: InkWell(
              onTap: () async {
                final now = DateTime.now();
                final startLimit = _startDate ?? now;
                final initial = _endDate ?? _startDate ?? now;
                final picked = await showDatePicker(
                  context: context,
                  initialDate: initial.isBefore(startLimit) ? startLimit : initial,
                  firstDate: startLimit,
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() {
                    _endDate = picked;
                    _isDirty = true;
                  });
                }
              },
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                _endDate == null ? 'indefinite' : formatNumericDate(_endDate!),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _endDate == null ? Colors.grey : Colors.black87,
                ),
                maxLines: 1,
                softWrap: false,
                ),
              ),
            ),
          ),
          if (_endDate != null)
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: const Size(28, 28),
                maximumSize: const Size(28, 28),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.close, size: 14, color: Colors.grey),
              onPressed: () => setState(() {
                _endDate = null;
                _isDirty = true;
              }),
            ),
        ],
      ),
    );
  }

  Widget _sectionFrame({required String label, required Widget child, Widget? headerAction}) {
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label.toUpperCase(), style: AppText.sectionLabel)),
              if (headerAction != null) headerAction,
            ],
          ),
          const SizedBox(height: 4),
          child,
        ],
    );
  }

}
