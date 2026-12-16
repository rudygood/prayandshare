import 'package:flutter/material.dart';

import '../models/day_part.dart';
import '../models/prayer_models.dart';

DateTime normalizeDate(DateTime date) => DateTime(date.year, date.month, date.day);

class DailyPlanService {
  List<DailyInstance> instancesForDate({
    required DateTime date,
    required List<PrayerTopic> topics,
    required List<PrayerSchedule> schedules,
    required Map<DayPart, TimeOfDay> dayPartTimes,
    bool simpleMode = false,
  }) {
    final target = normalizeDate(date);
    final topicsById = {for (final topic in topics) topic.id: topic};
    final instances = <DailyInstance>[];

    for (final schedule in schedules) {
      if (schedule.deletedAt != null || schedule.isArchived) continue;
      final topic = topicsById[schedule.topicId];
      if (topic == null || topic.deletedAt != null) continue;

      final start = normalizeDate(schedule.startDate);
      if (target.isBefore(start)) continue;
      if (schedule.endDate != null && target.isAfter(normalizeDate(schedule.endDate!))) {
        continue;
      }

      final matches = switch (schedule.recurrenceType) {
        RecurrenceType.everyday => true,
        RecurrenceType.everyOtherDay => target.difference(start).inDays % 2 == 0,
        RecurrenceType.specificDays => schedule.specificWeekDays.contains(target.weekday),
      };
      // Event Prayer replaces the weekday pattern: an event item
      // appears on its date only, even if days were left set (Simple
      // mode defaults all days on a new item).
      final eventTime = topic.eventDateTime ?? schedule.eventDateTime;
      if (matches && simpleMode && eventTime == null) {
        // One checklist entry for the day, whatever times are stored.
        instances.add(
          DailyInstance(
            uniqueId: '${schedule.id}_day',
            topicId: topic.id,
            scheduleId: schedule.id,
            title: topic.title,
            part: DayPart.specific,
            effectiveTime: const TimeOfDay(hour: 0, minute: 0),
            displayTime: '',
          ),
        );
      }
      for (var i = 0; matches && !simpleMode && eventTime == null && i < schedule.times.length; i++) {
        final time = schedule.times[i];
        instances.add(
          DailyInstance(
            uniqueId: '${schedule.id}_$i',
            topicId: topic.id,
            scheduleId: schedule.id,
            title: topic.title,
            part: time.part,
            effectiveTime: time.effectiveTime(dayPartTimes),
            displayTime: time.label,
          ),
        );
      }

      if (eventTime != null && normalizeDate(eventTime.toLocal()) == target) {
        final local = eventTime.toLocal();
        final time = TimeOfDay.fromDateTime(local);
        instances.add(
          DailyInstance(
            uniqueId: '${schedule.id}_event',
            topicId: topic.id,
            scheduleId: schedule.id,
            title: topic.title,
            part: DayPart.specific,
            effectiveTime: time,
            displayTime: '${formatTimeOfDay(time)} ${local.timeZoneName}',
          ),
        );
      }
    }

    instances.sort((a, b) {
      final aMinutes = a.effectiveTime.hour * 60 + a.effectiveTime.minute;
      final bMinutes = b.effectiveTime.hour * 60 + b.effectiveTime.minute;
      return aMinutes.compareTo(bMinutes);
    });
    return instances;
  }

  Map<String, List<DailyInstance>> groupInstances(List<DailyInstance> instances,
      {bool simpleMode = false}) {
    if (simpleMode) {
      // Day entries first (alphabetical), then timed events by time.
      final day = instances.where((i) => i.displayTime.isEmpty).toList()
        ..sort((a, b) => a.title.compareTo(b.title));
      final events = instances.where((i) => i.displayTime.isNotEmpty).toList();
      return {
        if (day.isNotEmpty) '': day,
        for (final event in events) event.displayTime: [event],
      };
    }
    final groups = <String, List<DailyInstance>>{};
    for (final instance in instances) {
      final timeText = formatTimeOfDay(instance.effectiveTime);
      // Event headings carry the viewer's time zone (in displayTime).
      final key = instance.part == DayPart.specific
          ? instance.displayTime
          : '${instance.part.label.toUpperCase()} ($timeText)';
      groups.putIfAbsent(key, () => []).add(instance);
    }
    return groups;
  }
}
