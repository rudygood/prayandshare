import 'package:flutter/material.dart';

enum DayPart { morning, midday, evening, night, specific }

extension DayPartName on DayPart {
  String get label {
    switch (this) {
      case DayPart.morning:
        return 'Morning';
      case DayPart.midday:
        return 'Midday';
      case DayPart.evening:
        return 'Evening';
      case DayPart.night:
        return 'Night';
      case DayPart.specific:
        return 'Specific Time';
    }
  }
}

const Map<DayPart, TimeOfDay> defaultDayPartTimes = {
  DayPart.morning: TimeOfDay(hour: 7, minute: 0),
  DayPart.midday: TimeOfDay(hour: 12, minute: 0),
  DayPart.evening: TimeOfDay(hour: 18, minute: 0),
  DayPart.night: TimeOfDay(hour: 21, minute: 0),
};

class TopicTime {
  const TopicTime({required this.part, this.specificTime});

  final DayPart part;
  final TimeOfDay? specificTime;

  TimeOfDay effectiveTime(Map<DayPart, TimeOfDay> settings) {
    if (part == DayPart.specific) {
      return specificTime ?? const TimeOfDay(hour: 12, minute: 0);
    }
    return settings[part] ?? defaultDayPartTimes[part]!;
  }

  String get label {
    if (part == DayPart.specific && specificTime != null) {
      final t = specificTime!;
      final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
      final minute = t.minute.toString().padLeft(2, '0');
      final period = t.period == DayPeriod.am ? 'AM' : 'PM';
      return '$hour:$minute $period';
    }
    return part.label;
  }

  Map<String, dynamic> toMap() {
    return {
      'part': part.name,
      'specificTime': part == DayPart.specific && specificTime != null
          ? '${specificTime!.hour}:${specificTime!.minute}'
          : null,
    };
  }

  factory TopicTime.fromMap(Map<String, dynamic> map) {
    final part = DayPart.values.firstWhere(
      (value) => value.name == map['part'],
      orElse: () => DayPart.morning,
    );
    TimeOfDay? specific;
    final raw = map['specificTime'] as String?;
    if (raw != null) {
      final pieces = raw.split(':');
      specific = TimeOfDay(hour: int.parse(pieces[0]), minute: int.parse(pieces[1]));
    }
    return TopicTime(part: part, specificTime: specific);
  }
}

String formatTimeOfDay(TimeOfDay time) {
  final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = time.period == DayPeriod.am ? 'AM' : 'PM';
  return '$hour:$minute $period';
}
