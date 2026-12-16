import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayandshare/models/day_part.dart';
import 'package:prayandshare/models/prayer_models.dart';
import 'package:prayandshare/services/daily_plan_service.dart';

void main() {
  test('shared topic without a schedule stays out of Daily', () {
    final service = DailyPlanService();
    final topic = PrayerTopic(
      id: 'shared1',
      ownerId: 'other',
      origAuthorName: 'Other',
      title: 'Shared request',
      circleId: 'circle1',
    );

    final instances = service.instancesForDate(
      date: DateTime(2026, 12, 3),
      topics: [topic],
      schedules: const [],
      dayPartTimes: defaultDayPartTimes,
    );

    expect(instances, isEmpty);
  });

  test('adopted topic uses adopter schedule and day-part settings', () {
    final service = DailyPlanService();
    final topic = PrayerTopic(
      id: 'adopted1',
      ownerId: 'me',
      origAuthorName: 'Other',
      title: 'Adopted request',
      sourceTopicId: 'shared1',
      sourceCircleId: 'circle1',
    );
    final schedule = PrayerSchedule(
      id: 'sched1',
      topicId: 'adopted1',
      userId: 'me',
      times: const [TopicTime(part: DayPart.morning)],
      recurrenceType: RecurrenceType.everyday,
      specificWeekDays: const [],
      startDate: DateTime(2026, 12, 1),
    );

    final instances = service.instancesForDate(
      date: DateTime(2026, 12, 3),
      topics: [topic],
      schedules: [schedule],
      dayPartTimes: const {DayPart.morning: TimeOfDay(hour: 6, minute: 30)},
    );

    expect(instances, hasLength(1));
    expect(instances.single.effectiveTime, const TimeOfDay(hour: 6, minute: 30));
  });

  test('simple mode gives one entry per day regardless of stored times', () {
    final service = DailyPlanService();
    final topic = PrayerTopic(
      id: 't1',
      ownerId: 'me',
      origAuthorName: 'Me',
      title: 'Simple request',
    );
    final schedule = PrayerSchedule(
      id: 's1',
      topicId: 't1',
      userId: 'me',
      times: const [
        TopicTime(part: DayPart.morning),
        TopicTime(part: DayPart.evening),
      ],
      recurrenceType: RecurrenceType.specificDays,
      specificWeekDays: const [3],
      startDate: DateTime(2026, 12, 1),
    );

    // 2026-12-02 is a Wednesday (weekday 3).
    final instances = service.instancesForDate(
      date: DateTime(2026, 12, 2),
      topics: [topic],
      schedules: [schedule],
      dayPartTimes: defaultDayPartTimes,
      simpleMode: true,
    );

    expect(instances, hasLength(1));
    expect(instances.single.displayTime, isEmpty);
    final groups = service.groupInstances(instances, simpleMode: true);
    expect(groups.keys, ['']);
  });

  test('event-only item appears on its date with no schedule days', () {
    final service = DailyPlanService();
    final topic = PrayerTopic(
      id: 'ev1',
      ownerId: 'me',
      origAuthorName: 'Me',
      title: 'Surgery',
      eventDateTime: DateTime(2026, 12, 20, 9),
    );
    final schedule = PrayerSchedule(
      id: 'evs1',
      topicId: 'ev1',
      userId: 'me',
      times: const [],
      recurrenceType: RecurrenceType.specificDays,
      specificWeekDays: const [],
      startDate: DateTime(2026, 12, 1),
      eventDateTime: DateTime(2026, 12, 20, 9),
    );
    final instances = service.instancesForDate(
      date: DateTime(2026, 12, 20),
      topics: [topic],
      schedules: [schedule],
      dayPartTimes: defaultDayPartTimes,
      simpleMode: true,
    );
    expect(instances, hasLength(1));
    expect(instances.single.displayTime, isNotEmpty);
  });
}
