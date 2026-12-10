import 'package:flutter/material.dart';

import 'day_part.dart';

class PrayerTopic {
  const PrayerTopic({
    required this.id,
    required this.ownerId,
    required this.origAuthorName,
    required this.title,
    this.circleId,
    this.origCircleId,
    this.origCircleName,
    this.sourceTopicId,
    this.sourceCircleId,
    this.recommendedTime,
    this.eventDateTime,
    this.deletedAt,
    this.createdAt,
    this.modifiedAt,
  });

  final String id;
  final String ownerId;

  /// Snapshot of the author's display name when the item was created.
  /// Support readability only; display joins the live name from the
  /// author's public profile. Never updated after creation.
  final String origAuthorName;
  final String title;
  final String? circleId;

  /// The original circle the item was first adopted in. Null until
  /// first adoption, so its presence also indicates adoption. Once
  /// set it never changes: it explains the adopter/note linkage left
  /// behind if the item is made private, and an adopted item can
  /// return to this circle but never move to another.
  final String? origCircleId;

  /// Snapshot of the circle's name when the item was shared to it.
  /// Support readability only; display uses the live circle name.
  final String? origCircleName;
  final String? sourceTopicId;
  final String? sourceCircleId;
  final TopicTime? recommendedTime;
  final DateTime? eventDateTime;
  final DateTime? deletedAt;
  final DateTime? createdAt;
  final DateTime? modifiedAt;

  bool get isShared => circleId != null;
  bool get isActive => deletedAt == null;
}

enum RecurrenceType { everyday, everyOtherDay, specificDays }

class PrayerSchedule {
  const PrayerSchedule({
    required this.id,
    required this.topicId,
    required this.userId,
    required this.times,
    required this.recurrenceType,
    required this.specificWeekDays,
    required this.startDate,
    this.endDate,
    this.eventDateTime,
    this.isArchived = false,
    this.deletedAt,
  });

  final String id;
  final String topicId;
  final String userId;
  final List<TopicTime> times;
  final RecurrenceType recurrenceType;
  final List<int> specificWeekDays;
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime? eventDateTime;
  final bool isArchived;
  final DateTime? deletedAt;
}

class TopicNote {
  const TopicNote({
    required this.id,
    required this.authorId,
    required this.origAuthorName,
    required this.text,
    required this.isPrivate,
    this.createdAt,
    this.modifiedAt,
  });

  final String id;
  final String authorId;

  /// Snapshot of the author's display name when the note was created.
  /// Support readability only; display joins the live name.
  final String origAuthorName;
  final String text;
  final bool isPrivate;
  final DateTime? createdAt;
  final DateTime? modifiedAt;
}

class PrayerCircle {
  const PrayerCircle({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    required this.adminIds,
  });

  final String id;
  final String name;
  final String ownerId;
  final List<String> memberIds;
  final List<String> adminIds;
}

class CircleInvite {
  const CircleInvite({
    required this.code,
    required this.circleId,
    required this.origCircleName,
    required this.inviterId,
    required this.origInviterName,
    required this.emailLower,
    required this.status,
    this.expiresAt,
    this.createdAt,
  });

  /// The invite code is also the document ID, which guarantees
  /// uniqueness and lets the join flow and the security rules
  /// fetch the invite directly by code.
  final String code;
  final String circleId;
  final String origCircleName;
  final String inviterId;
  final String origInviterName;
  final String emailLower;
  final String status;
  final DateTime? expiresAt;
  final DateTime? createdAt;

  bool get isPending => status == 'pending';
  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());
}

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    this.dayPartTimes = defaultDayPartTimes,
    this.notificationsEnabled = false,
    this.commentFontSize = 16,
    this.recencyThresholdHours = 48,
    this.themeMode = 'system',
  });

  final String uid;
  final String displayName;
  final String email;
  final Map<DayPart, TimeOfDay> dayPartTimes;
  final bool notificationsEnabled;
  final double commentFontSize;
  final int recencyThresholdHours;
  final String themeMode;
}

class DailyInstance {
  const DailyInstance({
    required this.uniqueId,
    required this.topicId,
    required this.scheduleId,
    required this.title,
    required this.part,
    required this.effectiveTime,
    required this.displayTime,
  });

  final String uniqueId;
  final String topicId;
  final String scheduleId;
  final String title;
  final DayPart part;
  final TimeOfDay effectiveTime;
  final String displayTime;
}
