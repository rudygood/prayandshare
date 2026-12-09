import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/repositories.dart';
import '../models/day_part.dart';
import '../models/prayer_models.dart';
import '../services/daily_plan_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/time_utils.dart';
import '../widgets/brace_highlight.dart';
import 'topic_detail_screen.dart';

class DailyScreen extends StatefulWidget {
  const DailyScreen({
    super.key,
    required this.uid,
    required this.authorName,
    required this.names,
    required this.circles,
    required this.dayPartTimes,
    required this.recencyThresholdHours,
    required this.commentFontSize,
  });

  final String uid;
  final String authorName;

  /// Live display names by uid, from public profiles.
  final Map<String, String> names;
  final List<PrayerCircle> circles;
  final Map<DayPart, TimeOfDay> dayPartTimes;
  final int recencyThresholdHours;
  final double commentFontSize;

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  PageController? _pageController;
  final int todayIndex = 5000;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: todayIndex, viewportFraction: 0.14);
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _openNewItem() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TopicDetailScreen(
          uid: widget.uid,
          authorName: widget.authorName,
          names: widget.names,
          circles: widget.circles,
          dayPartTimes: widget.dayPartTimes,
          commentFontSize: widget.commentFontSize,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = FirebaseFirestore.instance;
    final today = DateTime.now();
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: Image.asset('assets/icon/prayandshare_icon.png'),
        ),
        title: const Text('PrayAndShare: Daily Prayers', style: AppText.appBarTitle),
        backgroundColor: theme.colorScheme.tertiary,
        elevation: 0,
        actions: [
          StreamBuilder(
            stream: Stream.periodic(const Duration(seconds: 1)),
            builder: (context, snapshot) {
              return Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  formatClock(DateTime.now()),
                  style: const TextStyle(fontWeight: FontWeight.w400, color: Colors.white, fontSize: 14),
                ),
              );
            },
          ),
          IconButton(
            onPressed: _openNewItem,
            icon: const Icon(Icons.add_circle, color: Colors.white, size: 28),
            tooltip: 'Add Item',
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: TopicRepository(db).watchOwnTopics(widget.uid),
        builder: (context, topicSnapshot) {
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: ScheduleRepository(db).watchSchedules(widget.uid),
            builder: (context, scheduleSnapshot) {
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: CompletionRepository(db).watchAllCompletions(widget.uid),
                builder: (context, completionSnapshot) {
                  final topics = (topicSnapshot.data?.docs ?? []).map(topicFromDoc).toList();
                  final schedules = (scheduleSnapshot.data?.docs ?? []).map(scheduleFromDoc).toList();
                  final completedIds = <String>{};
                  for (final doc in completionSnapshot.data?.docs ?? []) {
                    if (doc.data()['completed'] == true) completedIds.add(doc.id);
                  }
                  final service = DailyPlanService();
                  final dayPartTimes = widget.dayPartTimes;
                  double ratioFor(DateTime date) {
                    final instances = service.instancesForDate(
                      date: date,
                      topics: topics,
                      schedules: schedules,
                      dayPartTimes: dayPartTimes,
                    );
                    if (instances.isEmpty) return 0;
                    final done = instances
                        .where((i) => completedIds.contains('${dateKey(date)}_${i.uniqueId}'))
                        .length;
                    return done / instances.length;
                  }

                  final instances = service.instancesForDate(
                    date: _selectedDate,
                    topics: topics,
                    schedules: schedules,
                    dayPartTimes: dayPartTimes,
                  );
                  final groups = service.groupInstances(instances);
                  return Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.only(top: 12, bottom: 8),
                        decoration: BoxDecoration(
                          color: theme.brightness == Brightness.dark
                              ? theme.colorScheme.primary
                              : theme.colorScheme.secondary,
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const SizedBox(width: 44),
                                Expanded(
                                  child: Center(
                                    child: Text(
                                      formatFullDate(_selectedDate),
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: theme.brightness == Brightness.dark ? Colors.white : Colors.black,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 44,
                                  child: (!DateUtils.isSameDay(_selectedDate, today) &&
                                          _selectedDate.isBefore(today))
                                      ? IconButton(
                                          visualDensity: VisualDensity.compact,
                                          padding: EdgeInsets.zero,
                                          icon: Icon(
                                            Icons.chevron_left,
                                            size: 32,
                                            color: theme.colorScheme.primary,
                                          ),
                                          onPressed: () {
                                            _pageController?.animateToPage(
                                              todayIndex,
                                              duration: const Duration(milliseconds: 400),
                                              curve: Curves.easeInOut,
                                            );
                                            setState(() => _selectedDate = today);
                                          },
                                        )
                                      : null,
                                ),
                              ],
                            ),
                            SizedBox(
                              height: 65,
                              child: PageView.builder(
                                controller: _pageController,
                                onPageChanged: (index) {
                                  final currentDate = today.add(Duration(days: index - todayIndex));
                                  setState(() => _selectedDate = currentDate);
                                },
                                itemBuilder: (context, index) {
                                  final currentDate = today.add(Duration(days: index - todayIndex));
                                  final isSelected = DateUtils.isSameDay(currentDate, _selectedDate);
                                  final ratio = ratioFor(currentDate);
                                  BoxDecoration decoration;
                                  if (ratio == 1) {
                                    decoration = BoxDecoration(
                                      color: theme.colorScheme.primary,
                                      borderRadius: BorderRadius.circular(4),
                                    );
                                  } else if (ratio > 0) {
                                    decoration = BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          theme.colorScheme.primary,
                                          theme.colorScheme.primary.withValues(alpha: 0.1),
                                        ],
                                        stops: [ratio, ratio],
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    );
                                  } else {
                                    decoration = BoxDecoration(
                                      color: Colors.transparent,
                                      borderRadius: BorderRadius.circular(4),
                                    );
                                  }
                                  return GestureDetector(
                                    onTap: () {
                                      _pageController?.animateToPage(
                                        index,
                                        duration: const Duration(milliseconds: 400),
                                        curve: Curves.easeInOut,
                                      );
                                      setState(() => _selectedDate = currentDate);
                                    },
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: isSelected ? theme.colorScheme.primary : Colors.transparent,
                                              width: 1.5,
                                            ),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            weekdayNames[currentDate.weekday - 1].substring(0, 1),
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                                              color: isSelected
                                                  ? (theme.brightness == Brightness.dark
                                                        ? Colors.white
                                                        : theme.colorScheme.primary)
                                                  : (theme.brightness == Brightness.dark
                                                        ? Colors.white70
                                                        : Colors.black87),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Container(
                                          width: 26,
                                          height: 26,
                                          decoration: decoration.copyWith(
                                            border: Border.all(
                                              color: isSelected ? theme.colorScheme.primary : Colors.grey.shade400,
                                              width: isSelected ? 1.5 : 1,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: instances.isEmpty
                            ? const Center(
                                child: Text(
                                  'Nothing scheduled for this day.',
                                  style: TextStyle(fontSize: 16, color: Colors.grey),
                                ),
                              )
                            : _groupedList(groups, topics, schedules, completedIds, theme),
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

  Widget _groupedList(
    Map<String, List<DailyInstance>> groups,
    List<PrayerTopic> topics,
    List<PrayerSchedule> schedules,
    Set<String> completedIds,
    ThemeData theme,
  ) {
    final dayKey = dateKey(_selectedDate);
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      children: [
        for (final entry in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 0, 4),
            child: Text(entry.key.toUpperCase(), style: AppText.groupHeader),
          ),
          for (final instance in entry.value)
            Builder(
              builder: (context) {
                final isCompleted = completedIds.contains('${dayKey}_${instance.uniqueId}');
                final topic = topics.where((t) => t.id == instance.topicId).firstOrNull;
                final schedule = schedules.where((s) => s.id == instance.scheduleId).firstOrNull;
                final modified = topic?.modifiedAt ?? DateTime.now();
                final circleName = topic?.circleId == null
                    ? null
                    : widget.circles.where((c) => c.id == topic!.circleId).map((c) => c.name).firstOrNull;
                final authorText = topic == null
                    ? 'Me'
                    : resolveAuthorName(
                        authorId: topic.ownerId,
                        uid: widget.uid,
                        names: widget.names,
                        origStamp: topic.origAuthorName,
                      );
                return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                        decoration: BoxDecoration(
                          color: theme.brightness == Brightness.dark ? Colors.grey.shade900 : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isCompleted
                                ? Colors.transparent
                                : (theme.brightness == Brightness.dark
                                      ? Colors.grey.shade800
                                      : Colors.grey.shade300),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Row(
                          children: [
                            IconButton(
                              padding: const EdgeInsets.all(4),
                              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                              onPressed: () {
                                CompletionRepository(FirebaseFirestore.instance).setCompleted(
                                  uid: widget.uid,
                                  instance: instance,
                                  dayKey: dayKey,
                                  completed: !isCompleted,
                                );
                              },
                              icon: Icon(
                                isCompleted ? Icons.check_circle : Icons.circle_outlined,
                                color: isCompleted ? theme.colorScheme.primary : Colors.grey.shade600,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: topic == null
                                    ? null
                                    : () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => TopicDetailScreen(
                                              uid: widget.uid,
                                              authorName: widget.authorName,
                                              names: widget.names,
                                              topic: topic,
                                              schedule: schedule,
                                              circles: widget.circles,
                                              dayPartTimes: widget.dayPartTimes,
                                              commentFontSize: widget.commentFontSize,
                                            ),
                                          ),
                                        );
                                      },
                                child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    instance.title,
                                    style: TextStyle(
                                      fontSize: 16,
                                      decoration: isCompleted ? TextDecoration.lineThrough : null,
                                      color: isCompleted
                                          ? Colors.grey.shade600
                                          : (theme.brightness == Brightness.dark ? Colors.white : Colors.black87),
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (circleName != null)
                                    Text(
                                      circleName,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  Text(
                                    '$authorText • ${formatAbbreviatedAge(modified)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade900,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      ),
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 8,
                        width: 32,
                        child: BraceHighlight(
                          color: isCompleted
                              ? Colors.grey.shade500
                              : (isRecent(modified, windowHours: widget.recencyThresholdHours)
                                    ? AppColors.recent
                                    : theme.colorScheme.primary),
                          wrapWidth: 8,
                        ),
                      ),
                    ],
                  );
              },
            ),
        ],
      ],
    );
  }
}
