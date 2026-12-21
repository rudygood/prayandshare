import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/repositories.dart';
import '../models/day_part.dart';
import '../models/prayer_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/time_utils.dart';
import '../widgets/app_header_title.dart';
import '../widgets/brace_highlight.dart';
import 'topic_detail_screen.dart';

class ItemsScreen extends StatefulWidget {
  const ItemsScreen({
    super.key,
    required this.uid,
    required this.authorName,
    required this.names,
    required this.circles,
    required this.dayPartTimes,
    this.defaultDayPart = DayPart.morning,
    this.simpleMode = false,
    required this.recencyThresholdHours,
    required this.commentFontSize,
  });

  final String uid;
  final String authorName;

  /// Live display names by uid, from public profiles.
  final Map<String, String> names;
  final List<PrayerCircle> circles;
  final Map<DayPart, TimeOfDay> dayPartTimes;
  final DayPart defaultDayPart;
  final bool simpleMode;
  final int recencyThresholdHours;
  final double commentFontSize;

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  bool _isSearchMode = false;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  int _selectedTabIndex = 0;

  /// Swipe-left card actions: only one card is revealed at a time.
  static const double _actionRevealWidth = 56;
  String? _revealedCardKey;
  String? _draggingCardKey;
  double _cardDragOffset = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatDaysDisplay(List<int> scheduledDays) {
    if (scheduledDays.length == 7) return 'Daily';
    const dayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final buffer = StringBuffer('Days: ');
    for (var day = 1; day <= 7; day++) {
      buffer.write(scheduledDays.contains(day) ? dayInitials[day - 1] : '•');
    }
    return buffer.toString();
  }

  String _scheduleLine(PrayerSchedule schedule, PrayerTopic topic) {
    final event = topic.eventDateTime ?? schedule.eventDateTime;
    final days = _formatDaysDisplay(schedule.specificWeekDays);
    if (event != null) {
      final local = event.toLocal();
      final before = schedule.eventDaysBefore;
      final after = schedule.eventDaysAfter;
      final surround = (before > 0 || after > 0)
          ? '$before<days>$after'
          : '';
      return 'Event ${formatShortDate(local)} ${formatClock(local)} '
          '${local.timeZoneName}'
          '${surround.isEmpty ? '' : '\n$surround'}';
    }
    if (widget.simpleMode || schedule.times.isEmpty) return days;
    return '$days (${schedule.times.map((t) => t.label).join(', ')})';
  }

  String? _circleName(PrayerTopic topic) {
    if (topic.circleId == null) return null;
    return widget.circles.where((c) => c.id == topic.circleId).map((c) => c.name).firstOrNull ?? 'Unknown';
  }

  String _authorDisplayName(PrayerTopic topic) {
    return resolveAuthorName(
      authorId: topic.ownerId,
      uid: widget.uid,
      names: widget.names,
      origStamp: topic.origAuthorName,
    );
  }

  void _openDetail(PrayerTopic? topic, PrayerSchedule? schedule, {bool edit = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TopicDetailScreen(
          uid: widget.uid,
          authorName: widget.authorName,
          names: widget.names,
          topic: topic,
          schedule: schedule,
          startInEditMode: edit,
          circles: widget.circles,
          dayPartTimes: widget.dayPartTimes,
          defaultDayPart: widget.defaultDayPart,
          simpleMode: widget.simpleMode,
          recencyThresholdHours: widget.recencyThresholdHours,
          commentFontSize: widget.commentFontSize,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = FirebaseFirestore.instance;
    final circleIds = widget.circles.map((c) => c.id).toList();
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        leading: Padding(
          padding: const EdgeInsets.all(2),
          child: Image.asset('assets/icon/prayandshare_icon.png'),
        ),
        title: AppHeaderTitle(
          tabLabel: _isSearchMode ? 'Search Prayer Items' : 'Prayer Items',
        ),
        backgroundColor: theme.colorScheme.tertiary,
        actions: [
          IconButton(
            icon: Icon(_isSearchMode ? Icons.search_off : Icons.search, color: Colors.white),
            tooltip: _isSearchMode ? 'Close Search' : 'Search',
            onPressed: () {
              setState(() {
                _isSearchMode = !_isSearchMode;
                if (!_isSearchMode) {
                  _searchQuery = '';
                  _searchController.clear();
                }
              });
            },
          ),
          IconButton(
            onPressed: () => _openDetail(null, null),
            icon: const Icon(Icons.add_circle, color: Colors.white, size: 28),
            tooltip: 'Add Topic',
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: TopicRepository(db).watchOwnTopics(widget.uid),
        builder: (context, ownSnapshot) {
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: TopicRepository(db).watchSharedTopics(circleIds),
            builder: (context, sharedSnapshot) {
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: ScheduleRepository(db).watchSchedules(widget.uid),
                builder: (context, scheduleSnapshot) {
                  final ownTopics = (ownSnapshot.data?.docs ?? []).map(topicFromDoc).toList();
                  final sharedTopics = (sharedSnapshot.data?.docs ?? []).map(topicFromDoc).toList();
                  final schedules = (scheduleSnapshot.data?.docs ?? []).map(scheduleFromDoc).toList();
                  final scheduleByTopic = <String, PrayerSchedule>{};
                  for (final schedule in schedules) {
                    scheduleByTopic[schedule.topicId] = schedule;
                  }
                  final allTopics = <String, PrayerTopic>{};
                  for (final topic in [...ownTopics, ...sharedTopics]) {
                    allTopics[topic.id] = topic;
                  }
                  final myTopics = <PrayerTopic>[];
                  final archivedTopics = <PrayerTopic>[];
                  for (final schedule in schedules) {
                    final topic = allTopics[schedule.topicId];
                    if (topic == null || topic.deletedAt != null) continue;
                    if (schedule.isArchived) {
                      archivedTopics.add(topic);
                    } else {
                      myTopics.add(topic);
                    }
                  }
                  final scheduledIds = schedules.map((s) => s.topicId).toSet();
                  final scheduledActiveIds = schedules
                      .where((s) => !s.isArchived)
                      .map((s) => s.topicId)
                      .toSet();
                  final sharedItems =
                      sharedTopics.where((t) => t.deletedAt == null).toList();
                  final sharedNew = sharedItems
                      .where((t) => t.ownerId != widget.uid && !scheduledIds.contains(t.id))
                      .toList();
                  final sharedAdopted = sharedItems
                      .where((t) => scheduledActiveIds.contains(t.id))
                      .toList();
                  int byModified(PrayerTopic a, PrayerTopic b) {
                    return (b.modifiedAt ?? DateTime(0)).compareTo(a.modifiedAt ?? DateTime(0));
                  }

                  myTopics.sort(byModified);
                  sharedNew.sort(byModified);
                  sharedAdopted.sort(byModified);
                  archivedTopics.sort(byModified);
                  return Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                        color: theme.scaffoldBackgroundColor,
                        child: Row(
                          children: [
                            Expanded(child: _tabButton('My Items', 0, theme)),
                            const SizedBox(width: 6),
                            Expanded(child: _tabButton('Circle Items', 1, theme)),
                            const SizedBox(width: 6),
                            Expanded(child: _tabButton('Archived', 2, theme)),
                          ],
                        ),
                      ),
                      if (sharedSnapshot.hasError)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            'Could not load circle items: ${sharedSnapshot.error}',
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      if (_isSearchMode)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                          color: theme.brightness == Brightness.dark
                              ? theme.colorScheme.primary.withValues(alpha: 0.15)
                              : theme.colorScheme.primary.withValues(alpha: 0.05),
                          child: TextField(
                            controller: _searchController,
                            autofocus: true,
                            maxLines: 1,
                            style: const TextStyle(fontSize: 14),
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              hintText: 'Search by title or author...',
                              hintStyle: const TextStyle(fontSize: 14),
                              prefixIcon: const Icon(Icons.search, size: 20),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear, size: 20),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                  : null,
                              filled: true,
                              fillColor: theme.brightness == Brightness.dark ? Colors.grey.shade900 : Colors.white,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onChanged: (value) => setState(() => _searchQuery = value),
                          ),
                        ),
                      Expanded(
                        child: IndexedStack(
                          index: _selectedTabIndex,
                          children: [
                            _flatList(myTopics, scheduleByTopic, false, theme),
                            _circleItemsList(sharedNew, sharedAdopted, scheduleByTopic, theme),
                            _flatList(archivedTopics, scheduleByTopic, true, theme),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _tabButton(String label, int index, ThemeData theme) {
    final isActive = _selectedTabIndex == index;
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isActive
        ? theme.colorScheme.primary
        : (isDark ? Colors.grey.shade900 : Colors.grey.shade300);
    final textColor = isActive
        ? Colors.white
        : (isDark ? Colors.white70 : Colors.black87);
    final borderColor = isActive
        ? theme.colorScheme.primary
        : (isDark ? Colors.grey.shade800 : Colors.grey.shade300);
    return InkWell(
      onTap: () => setState(() {
        _selectedTabIndex = index;
        _revealedCardKey = null;
      }),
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
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: textColor),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _flatList(
    List<PrayerTopic> topics,
    Map<String, PrayerSchedule> schedules,
    bool isArchived,
    ThemeData theme, {
    String group = 'my',
  }) {
    final filtered = topics.where((topic) {
      if (_searchQuery.isEmpty) return true;
      final query = _searchQuery.toLowerCase();
      return topic.title.toLowerCase().contains(query) ||
          _authorDisplayName(topic).toLowerCase().contains(query);
    }).toList();
    if (filtered.isEmpty) {
      return const Center(child: Text('No items found.', style: TextStyle(color: Colors.grey)));
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final topic = filtered[index];
        return _topicCard(topic, schedules[topic.id], isArchived, theme, group: group);
      },
    );
  }

  Widget _circleItemsList(
    List<PrayerTopic> sharedNew,
    List<PrayerTopic> sharedAdopted,
    Map<String, PrayerSchedule> schedules,
    ThemeData theme,
  ) {
    List<PrayerTopic> filter(List<PrayerTopic> topics) {
      if (_searchQuery.isEmpty) return topics;
      final query = _searchQuery.toLowerCase();
      return topics
          .where((topic) =>
              topic.title.toLowerCase().contains(query) ||
              _authorDisplayName(topic).toLowerCase().contains(query))
          .toList();
    }

    final filteredNew = filter(sharedNew);
    final filteredAdopted = filter(sharedAdopted);
    if (filteredNew.isEmpty && filteredAdopted.isEmpty) {
      return const Center(child: Text('No circle items yet.', style: TextStyle(color: Colors.grey)));
    }
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      children: [
        _groupHeader('Shared', theme, first: true),
        if (filteredNew.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text('Nothing new from your circles.', style: TextStyle(color: Colors.grey)),
          )
        else
          for (final topic in filteredNew) _topicCard(topic, null, false, theme, group: 'shared'),
        _groupHeader('Adopted', theme),
        if (filteredAdopted.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text('Nothing adopted yet.', style: TextStyle(color: Colors.grey)),
          )
        else
          for (final topic in filteredAdopted)
            _topicCard(topic, schedules[topic.id], false, theme, group: 'adopted'),
      ],
    );
  }

  Widget _groupHeader(String label, ThemeData theme, {bool first = false}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(6, first ? 0 : 8, 6, 2),
      child: Text(label.toUpperCase(), style: AppText.groupHeader),
    );
  }

  Widget _topicCard(PrayerTopic topic, PrayerSchedule? schedule, bool isArchived, ThemeData theme,
      {String group = 'my'}) {
    final circleName = _circleName(topic);
    final modified = topic.modifiedAt ?? DateTime.now();
    final author = resolveAuthorName(
      authorId: topic.ownerId,
      uid: widget.uid,
      names: widget.names,
      origStamp: topic.origAuthorName,
    );
    // Saved without a schedule: no days, no times, no event. The
    // schedule line flags it "Not scheduled" instead of showing days.
    final isUnscheduled = schedule == null ||
        (schedule.times.isEmpty &&
            schedule.specificWeekDays.isEmpty &&
            schedule.eventDateTime == null &&
            topic.eventDateTime == null);
    final cardKey = '$group:${topic.id}:${isArchived ? 'archived' : 'active'}';
    final isRevealed = _revealedCardKey == cardKey;
    final isDragging = _draggingCardKey == cardKey;
    final dragOffset = isDragging
        ? _cardDragOffset
        : (isRevealed ? -_actionRevealWidth : 0.0);

    void closeActions() {
      if (_revealedCardKey == cardKey) {
        setState(() => _revealedCardKey = null);
      }
    }

    Widget actionButton({
      required IconData icon,
      required Color color,
      required String tooltip,
      required VoidCallback onPressed,
    }) {
      return IconButton(
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 36, height: 28),
        style: IconButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: const Size(36, 28),
          maximumSize: const Size(36, 28),
          padding: EdgeInsets.zero,
        ),
        tooltip: tooltip,
        onPressed: () {
          closeActions();
          onPressed();
        },
        icon: Icon(icon, size: 24, color: color),
      );
    }

    // The action panel is attached to the right side of the card,
    // off screen until a left swipe (or tapping the arrow) brings
    // the whole card-and-panel row left and the icons into view.
    // Text gets the full card width; the arrow is centered on the
    // right edge as an overlay so the title is least likely to wrap.
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth;
        return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: (_) {
              setState(() {
                _draggingCardKey = cardKey;
                _cardDragOffset = isRevealed ? -_actionRevealWidth : 0;
              });
            },
            onHorizontalDragUpdate: (details) {
              setState(() {
                _cardDragOffset =
                    (_cardDragOffset + details.delta.dx).clamp(-_actionRevealWidth, 0.0);
              });
            },
            onHorizontalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              var reveal = _cardDragOffset < -_actionRevealWidth / 2 || velocity < -300;
              if (velocity > 300) reveal = false;
              setState(() {
                _revealedCardKey = reveal ? cardKey : null;
                _draggingCardKey = null;
                _cardDragOffset = reveal ? -_actionRevealWidth : 0;
              });
            },
            onHorizontalDragCancel: () {
              final reveal = _cardDragOffset < -_actionRevealWidth / 2;
              setState(() {
                _revealedCardKey = reveal ? cardKey : null;
                _draggingCardKey = null;
                _cardDragOffset = reveal ? -_actionRevealWidth : 0;
              });
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: isDragging ? Duration.zero : const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  transform: Matrix4.translationValues(dragOffset, 0, 0),
                  child: SizedBox(
                    width: cardWidth,
                    child: Stack(
                          children: [
                            Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
                              decoration: BoxDecoration(
                                color: isArchived
                                    ? (theme.brightness == Brightness.dark
                                          ? Colors.grey.shade800
                                          : Colors.grey.shade50)
                                    : (theme.brightness == Brightness.dark
                                          ? Colors.grey.shade900
                                          : Colors.white),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: theme.brightness == Brightness.dark
                                      ? Colors.grey.shade800
                                      : Colors.grey.shade200,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: isArchived
                                    ? null
                                    : group == 'shared'
                                        ? () => _openDetail(topic, null, edit: true)
                                        : group == 'adopted'
                                            ? () => _openDetail(topic, schedule)
                                            : () => _openDetail(topic, schedule, edit: true),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      topic.title,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 17,
                                        height: 1.05,
                                        color: isArchived
                                            ? Colors.grey.shade700
                                            : (topic.isActive
                                                  ? (theme.brightness == Brightness.dark
                                                        ? Colors.white
                                                        : Colors.black87)
                                                  : Colors.grey.shade800),
                                        decoration: isArchived || !topic.isActive
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(right: 30),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            isUnscheduled
                                          ? 'Not scheduled'
                                          : _scheduleLine(schedule!, topic),
                                      style: TextStyle(
                                        fontSize: 12,
                                        height: 1.0,
                                        color: isUnscheduled
                                            ? (theme.brightness == Brightness.dark
                                                ? Colors.amber.shade300
                                                : Colors.orange.shade800)
                                            : Colors.grey.shade700,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      circleName == null
                                          ? 'Private'
                                          : 'Circle: $circleName',
                                      style: TextStyle(
                                        fontSize: 11,
                                        height: 1.0,
                                        color: circleName == null
                                            ? Colors.grey.shade900
                                            : AppColors.brand,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '$author • ${formatAbbreviatedAge(modified)}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        height: 1.0,
                                        color: Colors.grey.shade900,
                                        fontWeight: FontWeight.bold,
                                      ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              top: 0,
                              bottom: 6,
                              width: 32,
                              child: BraceHighlight(
                                color: isArchived
                                    ? Colors.grey.shade500
                                    : (isRecent(
                                            modified,
                                            windowHours: widget.recencyThresholdHours,
                                          )
                                          ? AppColors.recent
                                          : AppColors.brand),
                                wrapWidth: 8,
                              ),
                            ),
                            // Arrow centered on the right edge, overlaid
                            // so the title can use the full card width.
                            Positioned(
                              right: 2,
                              top: 0,
                              bottom: 6,
                              width: 28,
                              child: Center(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: (isArchived
                                            ? (theme.brightness == Brightness.dark
                                                  ? Colors.grey.shade800
                                                  : Colors.grey.shade50)
                                            : (theme.brightness == Brightness.dark
                                                  ? Colors.grey.shade900
                                                  : Colors.white))
                                        .withValues(alpha: 0.85),
                                    shape: BoxShape.circle,
                                  ),
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 28,
                                      minHeight: 36,
                                    ),
                                    tooltip: isRevealed ? 'Hide actions' : 'Show actions',
                                    onPressed: () {
                                      setState(() {
                                        _revealedCardKey = isRevealed ? null : cardKey;
                                      });
                                    },
                                    icon: Icon(
                                      isRevealed ? Icons.chevron_right : Icons.chevron_left,
                                      size: 24,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 6,
                  width: _actionRevealWidth,
                  child: AnimatedContainer(
                    duration: isDragging ? Duration.zero : const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    transform: Matrix4.translationValues(
                      _actionRevealWidth + dragOffset,
                      0,
                      0,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                            color: theme.brightness == Brightness.dark
                                ? Colors.grey.shade800
                                : AppColors.lavender,
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(12),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (!isArchived) ...[
                                actionButton(
                                  icon: Icons.speaker_notes_outlined,
                                  color: Colors.grey.shade700,
                                  tooltip: 'Notes',
                                  onPressed: () => _openDetail(topic, schedule),
                                ),
                                const SizedBox(height: 4),
                                actionButton(
                                  icon: Icons.archive_outlined,
                                  color: Colors.grey.shade700,
                                  tooltip: 'Archive',
                                  onPressed: () => _archiveConfirmation(schedule, topic),
                                ),
                              ],
                              if (isArchived) ...[
                                if (topic.ownerId == widget.uid) ...[
                                  actionButton(
                                    icon: Icons.delete_forever,
                                    color: Colors.red,
                                    tooltip: 'Delete',
                                    onPressed: () => _deleteConfirmation(topic),
                                  ),
                                  const SizedBox(height: 4),
                                ],
                                if (schedule != null)
                                  actionButton(
                                    icon: Icons.unarchive_outlined,
                                    color: Colors.green,
                                    tooltip: 'Unarchive',
                                    onPressed: () => _unarchiveSchedule(topic, schedule),
                                  ),
                              ],
                            ],
                          ),
                      ),
                    ),
                ),
              ],
            ),
        );
      },
    );
  }

  void _archiveConfirmation(PrayerSchedule? schedule, PrayerTopic topic) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          scrollable: true,
          title: const Text('Archive Item?'),
          content: Text('Are you sure you want to archive "${topic.title}"?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
            TextButton(
              onPressed: () async {
                if (schedule == null) {
                  await ScheduleRepository(FirebaseFirestore.instance)
                      .createEmptyArchivedSchedule(uid: widget.uid, topicId: topic.id);
                } else {
                  await TopicRepository(FirebaseFirestore.instance)
                      .archiveSchedule(schedule.id, true);
                  if (topic.ownerId != widget.uid) {
                    await ScheduleRepository(FirebaseFirestore.instance)
                        .removeAdopter(topicId: topic.id, uid: widget.uid);
                  }
                }
                Navigator.pop(context);
              },
              child: const Text('ARCHIVE', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _unarchiveSchedule(PrayerTopic topic, PrayerSchedule schedule) async {
    if (schedule.times.isEmpty &&
        schedule.specificWeekDays.isEmpty &&
        topic.ownerId != widget.uid) {
      // Empty archive marker for an unadopted shared item: deleting it
      // returns the item to Circle Items. The owner's own unscheduled
      // item keeps its empty schedule, so it returns to My Items.
      await ScheduleRepository(FirebaseFirestore.instance).deleteSchedule(schedule.id);
    } else {
      await TopicRepository(FirebaseFirestore.instance).archiveSchedule(schedule.id, false);
      if (topic.ownerId != widget.uid) {
        await ScheduleRepository(FirebaseFirestore.instance)
            .addAdopter(topicId: topic.id, uid: widget.uid, circleId: topic.circleId);
      }
    }
  }

  void _deleteConfirmation(PrayerTopic topic) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
          actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          scrollable: true,
          title: const Text('Delete Permanently?'),
          content: Text(
            'Are you sure you want to permanently delete "${topic.title}" and all its history? This action cannot be undone.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('CANCEL')),
            TextButton(
              onPressed: () async {
                bool blocked = false;
                bool checkFailed = false;
                try {
                  blocked = await TopicRepository(FirebaseFirestore.instance)
                      .hasActiveAdopters(topic.id);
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
                          'Other members are praying for "${topic.title}", so it cannot be deleted.',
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
                ).deleteTopicWithSchedules(topic.id, widget.uid);
              },
              child: const Text('DELETE', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }
}
