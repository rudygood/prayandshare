import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/day_part.dart';
import '../models/prayer_models.dart';
import 'firestore_paths.dart';

extension FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}


PrayerTopic topicFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final data = doc.data() ?? {};
  return PrayerTopic(
    id: doc.id,
    ownerId: data['ownerId'] as String? ?? '',
    origAuthorName:
        data['origAuthorName'] as String? ?? data['authorName'] as String? ?? '',
    title: data['title'] as String? ?? '',
    circleId: data['circleId'] as String?,
    origCircleId: data['origCircleId'] as String?,
    origCircleName: data['origCircleName'] as String?,
    sourceTopicId: data['sourceTopicId'] as String?,
    sourceCircleId: data['sourceCircleId'] as String?,
    recommendedTime: data['recommendedTime'] is Map
        ? TopicTime.fromMap(Map<String, dynamic>.from(data['recommendedTime'] as Map))
        : null,
    eventDateTime: (data['eventDateTime'] as Timestamp?)?.toDate(),
    eventDaysBefore: data['eventDaysBefore'] as int? ?? 0,
    eventDaysAfter: data['eventDaysAfter'] as int? ?? 0,
    deletedAt: (data['deletedAt'] as Timestamp?)?.toDate(),
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    modifiedAt: (data['modifiedAt'] as Timestamp?)?.toDate(),
  );
}

TopicNote noteFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final data = doc.data() ?? {};
  return TopicNote(
    id: doc.id,
    authorId: data['authorId'] as String? ?? '',
    origAuthorName:
        data['origAuthorName'] as String? ?? data['authorName'] as String? ?? '',
    text: data['text'] as String? ?? '',
    isPrivate: data['isPrivate'] as bool? ?? true,
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    modifiedAt: (data['modifiedAt'] as Timestamp?)?.toDate(),
  );
}

PrayerSchedule scheduleFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final data = doc.data() ?? {};
  final rawTimes = (data['times'] as List<dynamic>? ?? [])
      .map((item) => TopicTime.fromMap(Map<String, dynamic>.from(item as Map)))
      .toList();
  return PrayerSchedule(
    id: doc.id,
    topicId: data['topicId'] as String? ?? '',
    userId: data['userId'] as String? ?? '',
    times: rawTimes,
    recurrenceType: RecurrenceType.values.firstWhere(
      (value) => value.name == data['recurrenceType'],
      orElse: () => RecurrenceType.everyday,
    ),
    specificWeekDays: (data['specificWeekDays'] as List<dynamic>? ?? [])
        .map((item) => item as int)
        .toList(),
    startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
    endDate: (data['endDate'] as Timestamp?)?.toDate(),
    eventDateTime: (data['eventDateTime'] as Timestamp?)?.toDate(),
    eventDaysBefore: data['eventDaysBefore'] as int? ?? 0,
    eventDaysAfter: data['eventDaysAfter'] as int? ?? 0,
    isArchived: data['isArchived'] as bool? ?? false,
    deletedAt: (data['deletedAt'] as Timestamp?)?.toDate(),
  );
}

/// The user's default prayer time part, applied when the first
/// schedule day is chosen and no time is set yet.
DayPart defaultDayPartFrom(Map<String, dynamic>? data) {
  return DayPart.values.firstWhere(
    (value) => value.name == data?['defaultDayPart'] && value != DayPart.specific,
    orElse: () => DayPart.morning,
  );
}

Map<DayPart, TimeOfDay> dayPartTimesFrom(Map<String, dynamic>? data) {
  final raw = data?['dayPartTimes'] as Map<String, dynamic>?;
  if (raw == null) return defaultDayPartTimes;
  final result = Map<DayPart, TimeOfDay>.from(defaultDayPartTimes);
  for (final part in result.keys) {
    final value = raw[part.name] as String?;
    if (value == null) continue;
    final pieces = value.split(':');
    if (pieces.length == 2) {
      result[part] = TimeOfDay(
        hour: int.tryParse(pieces[0]) ?? result[part]!.hour,
        minute: int.tryParse(pieces[1]) ?? result[part]!.minute,
      );
    }
  }
  return result;
}

String dateKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

/// The name to display for an author: the live name from their public
/// profile, falling back to the orig snapshot stamped on the record,
/// falling back to 'Me' for the signed-in user and 'Unknown' for anyone
/// else. The fallbacks are insurance; every account is required to have
/// a name, so they should never fire.
String resolveAuthorName({
  required String authorId,
  required String uid,
  required Map<String, String> names,
  required String origStamp,
}) {
  final live = names[authorId];
  if (live != null && live.isNotEmpty) return live;
  if (origStamp.isNotEmpty &&
      origStamp != 'Owner' &&
      origStamp != 'Me' &&
      origStamp != 'User') {
    return origStamp;
  }
  return authorId == uid ? 'Me' : 'Unknown';
}

PrayerCircle circleFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final data = doc.data() ?? {};
  return PrayerCircle(
    id: doc.id,
    name: data['name'] as String? ?? '',
    ownerId: data['ownerId'] as String? ?? '',
    memberIds:
        (data['memberIds'] as List<dynamic>? ?? []).map((e) => e as String).toList(),
    adminIds:
        (data['adminIds'] as List<dynamic>? ?? []).map((e) => e as String).toList(),
  );
}

CircleInvite inviteFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final data = doc.data() ?? {};
  return CircleInvite(
    code: doc.id,
    circleId: data['circleId'] as String? ?? '',
    origCircleName: data['origCircleName'] as String? ?? '',
    inviterId: data['inviterId'] as String? ?? '',
    origInviterName: data['origInviterName'] as String? ?? '',
    emailLower: data['emailLower'] as String? ?? '',
    status: data['status'] as String? ?? '',
    expiresAt: (data['expiresAt'] as Timestamp?)?.toDate(),
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
  );
}

MemberSuggestion suggestionFromDoc(
  DocumentSnapshot<Map<String, dynamic>> doc,
) {
  final data = doc.data() ?? {};
  return MemberSuggestion(
    id: doc.id,
    emailLower: data['emailLower'] as String? ?? '',
    suggestedBy: data['suggestedBy'] as String? ?? '',
    origSuggesterName: data['origSuggesterName'] as String? ?? '',
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
  );
}

class TopicRepository {
  TopicRepository(this._db);

  final FirebaseFirestore _db;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchOwnTopics(String uid) {
    return _db
        .collection(FirestorePaths.topics)
        .where('ownerId', isEqualTo: uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchSharedTopics(
    List<String> circleIds,
  ) {
    if (circleIds.isEmpty) {
      return Stream.empty();
    }
    return _db
        .collection(FirestorePaths.topics)
        .where('circleId', whereIn: circleIds.take(30).toList())
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchSharedNotes(String topicId) {
    return _db
        .collection(FirestorePaths.notes(topicId))
        .where('isPrivate', isEqualTo: false)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchOwnPrivateNotes(
    String topicId,
    String uid,
  ) {
    return _db
        .collection(FirestorePaths.notes(topicId))
        .where('authorId', isEqualTo: uid)
        .where('isPrivate', isEqualTo: true)
        .snapshots();
  }

  Future<String?> saveTopicWithSchedule({
    required String uid,
    required String authorName,
    required String title,
    required String? circleId,
    String? origCircleId,
    String? circleName,
    required List<TopicTime> times,
    required List<int> specificWeekDays,
    required DateTime? startDate,
    required DateTime? endDate,
    required DateTime? eventDateTime,
    int eventDaysBefore = 0,
    int eventDaysAfter = 0,
    String? topicId,
    String? scheduleId,
    String? initialNote,
  }) async {
    final topicRef = topicId == null
        ? _db.collection(FirestorePaths.topics).doc()
        : _db.collection(FirestorePaths.topics).doc(topicId);
    final scheduleRef = scheduleId == null
        ? _db.collection(FirestorePaths.schedules).doc()
        : _db.collection(FirestorePaths.schedules).doc(scheduleId);
    final batch = _db.batch();
    batch.set(topicRef, {
      'ownerId': uid,
      'title': title.trim(),
      'circleId': circleId,
      'origCircleId': origCircleId,
      'origCircleName': circleId == null ? null : circleName,
      if (topicId == null) 'origAuthorName': authorName,
      'recommendedTime': times.isNotEmpty ? times.first.toMap() : null,
      'eventDateTime': eventDateTime == null
          ? null
          : Timestamp.fromDate(eventDateTime.toUtc()),
      'eventDaysBefore': eventDateTime == null ? 0 : eventDaysBefore,
      'eventDaysAfter': eventDateTime == null ? 0 : eventDaysAfter,
      'modifiedAt': FieldValue.serverTimestamp(),
      if (topicId == null) 'createdAt': FieldValue.serverTimestamp(),
      if (topicId == null) 'sourceTopicId': null,
      if (topicId == null) 'sourceCircleId': null,
    }, SetOptions(merge: true));
    batch.set(scheduleRef, {
      'topicId': topicRef.id,
      'userId': uid,
      'times': times.map((time) => time.toMap()).toList(),
      'recurrenceType': RecurrenceType.specificDays.name,
      'specificWeekDays': specificWeekDays,
      'startDate': Timestamp.fromDate(startDate ?? DateTime.now()),
      'endDate': endDate == null ? null : Timestamp.fromDate(endDate),
      'eventDateTime': eventDateTime == null
          ? null
          : Timestamp.fromDate(eventDateTime.toUtc()),
      'eventDaysBefore': eventDateTime == null ? 0 : eventDaysBefore,
      'eventDaysAfter': eventDateTime == null ? 0 : eventDaysAfter,
      'isArchived': false,
      'modifiedAt': FieldValue.serverTimestamp(),
      if (scheduleId == null) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
    if (topicId == null && initialNote != null && initialNote.trim().isNotEmpty) {
      try {
        await _db.collection(FirestorePaths.notes(topicRef.id)).doc().set({
          'authorId': uid,
          'origAuthorName': authorName,
          'text': initialNote.trim(),
          'isPrivate': true,
          'createdAt': FieldValue.serverTimestamp(),
          'modifiedAt': FieldValue.serverTimestamp(),
        });
      } on FirebaseException catch (e) {
        return e.code;
      }
    }
    return null;
  }

  Future<void> archiveSchedule(String scheduleId, bool archived) {
    return _db.collection(FirestorePaths.schedules).doc(scheduleId).set({
      'isArchived': archived,
      'modifiedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// True when someone other than the owner currently has an active
  /// schedule for the topic. The owner reads this before deleting: an
  /// item with active adopters cannot be deleted.
  Future<bool> hasActiveAdopters(String topicId) async {
    final snap = await _db.collection(FirestorePaths.adopters(topicId)).get();
    return snap.docs.isNotEmpty;
  }

  Future<void> deleteTopicWithSchedules(String topicId, String uid) async {
    final schedules = await _db
        .collection(FirestorePaths.schedules)
        .where('topicId', isEqualTo: topicId)
        .where('userId', isEqualTo: uid)
        .get();
    final batch = _db.batch();
    for (final doc in schedules.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_db.collection(FirestorePaths.topics).doc(topicId));
    await batch.commit();
  }
}

class ScheduleRepository {
  ScheduleRepository(this._db);

  final FirebaseFirestore _db;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchSchedules(String uid) {
    return _db
        .collection(FirestorePaths.schedules)
        .where('userId', isEqualTo: uid)
        .snapshots();
  }

  /// Adopt a shared topic: create only the adopter's own schedule for the
  /// shared topic. No copy of the topic is made, so the item keeps one
  /// note list. An adopter record is written in the same batch so the
  /// topic owner can see the item has active adopters.
  Future<void> saveScheduleForTopic({
    required String uid,
    required String topicId,
    required String? circleId,
    required List<TopicTime> times,
    required List<int> specificWeekDays,
    required DateTime? startDate,
    required DateTime? endDate,
    required DateTime? eventDateTime,
    int eventDaysBefore = 0,
    int eventDaysAfter = 0,
  }) async {
    final batch = _db.batch();
    batch.set(_db.collection(FirestorePaths.schedules).doc(), {
      'topicId': topicId,
      'userId': uid,
      'times': times.map((time) => time.toMap()).toList(),
      'recurrenceType': RecurrenceType.specificDays.name,
      'specificWeekDays': specificWeekDays,
      'startDate': Timestamp.fromDate(startDate ?? DateTime.now()),
      'endDate': endDate == null ? null : Timestamp.fromDate(endDate),
      'eventDateTime': eventDateTime == null
          ? null
          : Timestamp.fromDate(eventDateTime.toUtc()),
      'eventDaysBefore': eventDateTime == null ? 0 : eventDaysBefore,
      'eventDaysAfter': eventDateTime == null ? 0 : eventDaysAfter,
      'isArchived': false,
      'modifiedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(_db.collection(FirestorePaths.adopters(topicId)).doc(uid), {
      'adoptedAt': FieldValue.serverTimestamp(),
    });
    if (circleId != null) {
      // First adoption stamps the original circle. Merge so repeat
      // adoptions write the same value.
      batch.set(
        _db.collection(FirestorePaths.topics).doc(topicId),
        {'origCircleId': circleId},
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  /// Record that the user again has an active schedule for an adopted
  /// topic (after unarchiving it).
  Future<void> addAdopter({
    required String topicId,
    required String uid,
    String? circleId,
  }) async {
    final batch = _db.batch();
    batch.set(_db.collection(FirestorePaths.adopters(topicId)).doc(uid), {
      'adoptedAt': FieldValue.serverTimestamp(),
    });
    if (circleId != null) {
      batch.set(
        _db.collection(FirestorePaths.topics).doc(topicId),
        {'origCircleId': circleId},
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  /// Remove the adopter record when the user archives an adopted topic.
  Future<void> removeAdopter({required String topicId, required String uid}) {
    return _db.collection(FirestorePaths.adopters(topicId)).doc(uid).delete();
  }

  /// Archive marker for a shared topic the user has not adopted: an empty
  /// schedule, marked archived, so the item shows in the Archived tab
  /// through the same schedule join as everything else. It has no times
  /// and no days, so it never produces Daily entries.
  Future<void> createEmptyArchivedSchedule({
    required String uid,
    required String topicId,
  }) {
    return _db.collection(FirestorePaths.schedules).doc().set({
      'topicId': topicId,
      'userId': uid,
      'times': [],
      'recurrenceType': RecurrenceType.specificDays.name,
      'specificWeekDays': [],
      'startDate': Timestamp.fromDate(DateTime.now()),
      'endDate': null,
      'eventDateTime': null,
      'isArchived': true,
      'modifiedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteSchedule(String scheduleId) {
    return _db.collection(FirestorePaths.schedules).doc(scheduleId).delete();
  }
}

class NoteRepository {
  NoteRepository(this._db);

  final FirebaseFirestore _db;

  Future<void> saveNote({
    required String topicId,
    required String uid,
    required String authorName,
    required String text,
    required bool isPrivate,
    String? noteId,
    bool? isNewNote,
  }) {
    final creating = isNewNote ?? noteId == null;
    final ref = noteId == null
        ? _db.collection(FirestorePaths.notes(topicId)).doc()
        : _db.collection(FirestorePaths.notes(topicId)).doc(noteId);
    return ref.set({
      'authorId': uid,
      if (creating) 'origAuthorName': authorName,
      'text': text.trim(),
      'isPrivate': isPrivate,
      'modifiedAt': FieldValue.serverTimestamp(),
      if (creating) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteNote(String topicId, String noteId) {
    return _db.collection(FirestorePaths.notes(topicId)).doc(noteId).delete();
  }
}

class CompletionRepository {
  CompletionRepository(this._db);

  final FirebaseFirestore _db;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchCompletions(
    String uid,
    String dayKey,
  ) {
    return _db
        .collection(FirestorePaths.completions(uid))
        .where('date', isEqualTo: dayKey)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchAllCompletions(String uid) {
    return _db.collection(FirestorePaths.completions(uid)).snapshots();
  }

  Future<void> setCompleted({
    required String uid,
    required DailyInstance instance,
    required String dayKey,
    required bool completed,
  }) {
    return _db
        .collection(FirestorePaths.completions(uid))
        .doc('${dayKey}_${instance.uniqueId}')
        .set({
          'topicId': instance.topicId,
          'scheduleId': instance.scheduleId,
          'date': dayKey,
          'completed': completed,
          'modifiedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }
}

class CircleRepository {
  CircleRepository(this._db);

  final FirebaseFirestore _db;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchCircles(String uid) {
    return _db
        .collection(FirestorePaths.circles)
        .where('memberIds', arrayContains: uid)
        .snapshots();
  }

  Future<int> countOwnedCircles(String uid) async {
    final snap = await _db
        .collection(FirestorePaths.circles)
        .where('memberIds', arrayContains: uid)
        .get();
    return snap.docs.where((doc) => doc.data()['ownerId'] == uid).length;
  }

  Future<void> createCircle(String uid, String name) {
    return _db.collection(FirestorePaths.circles).doc().set({
      'name': name.trim(),
      'ownerId': uid,
      'memberIds': [uid],
      'adminIds': [uid],
      'createdAt': FieldValue.serverTimestamp(),
      'modifiedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchCircle(String circleId) {
    return _db.collection(FirestorePaths.circles).doc(circleId).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchInvites(String circleId) {
    return _db
        .collection(FirestorePaths.invites)
        .where('circleId', isEqualTo: circleId)
        .snapshots();
  }

  static const _codeAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  String _generateCode() {
    final random = Random.secure();
    return List.generate(
      6,
      (_) => _codeAlphabet[random.nextInt(_codeAlphabet.length)],
    ).join();
  }

  /// Create an email-bound invite and return its code. The code is
  /// the document ID; a transaction keeps a collision from
  /// overwriting another invite, and we simply mint a fresh code.
  Future<String> createInvite({
    required PrayerCircle circle,
    required String inviterId,
    required String inviterName,
    required String email,
  }) async {
    final emailLower = email.trim().toLowerCase();
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = _generateCode();
      final ref = _db.collection(FirestorePaths.invites).doc(code);
      try {
        await ref.set({
          'circleId': circle.id,
          'origCircleName': circle.name,
          'inviterId': inviterId,
          'origInviterName': inviterName,
          'emailLower': emailLower,
          'status': 'pending',
          'expiresAt': Timestamp.fromDate(
            DateTime.now().add(const Duration(days: 10)),
          ),
          'createdAt': FieldValue.serverTimestamp(),
          'modifiedAt': FieldValue.serverTimestamp(),
          'usedBy': null,
          'usedAt': null,
        });
        return code;
      } on FirebaseException catch (e) {
        // A collision with an existing invite reads as an update,
        // which the rules deny as permission-denied; mint a fresh
        // code and try again.
        if (e.code != 'permission-denied') rethrow;
        continue;
      }
    }
    throw StateError(
      'Could not create an invite code: permission denied on every '
      'attempt. The Firestore rules may need redeploying.',
    );
  }

  Future<void> revokeInvite(String code) {
    return _db.collection(FirestorePaths.invites).doc(code).update({
      'status': 'revoked',
      'modifiedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Join a circle with an invite code. The invite must be pending,
  /// unexpired, and issued to the signed-in verified email; the
  /// security rules check the same things, so a code alone is
  /// never enough. Returns the circle name for confirmation.
  Future<String> joinCircle({
    required String uid,
    required String email,
    required String code,
  }) async {
    final normalized = code.trim().toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    if (normalized.isEmpty) {
      throw StateError('Enter the invite code from your invitation.');
    }
    // Rules read email_verified from the ID token; make sure it is
    // current before the invite read.
    await FirebaseAuth.instance.currentUser?.getIdToken(true);
    final inviteRef = _db.collection(FirestorePaths.invites).doc(normalized);
    DocumentSnapshot<Map<String, dynamic>> inviteSnap;
    try {
      inviteSnap = await inviteRef.get();
    } on FirebaseException catch (e) {
      throw StateError('Reading the invitation was denied (${e.code}).');
    }
    if (!inviteSnap.exists) {
      throw StateError('That code was not found. Check it and try again.');
    }
    final invite = inviteFromDoc(inviteSnap);
    if (invite.status == 'used') {
      throw StateError('That code has already been used.');
    }
    if (invite.status != 'pending') {
      throw StateError('That invitation is no longer valid.');
    }
    if (invite.isExpired) {
      throw StateError('That invitation has expired. Ask for a new one.');
    }
    if (invite.emailLower != email.trim().toLowerCase()) {
      throw StateError(
        'That invitation was issued to a different email address. '
        'Sign in with the invited email to join.',
      );
    }
    final circleRef = _db.collection(FirestorePaths.circles).doc(invite.circleId);
    // Join first, then mark the invite used — NOT one batch. In a
    // batch the rules' get() on the invite can see it already
    // marked used, so validInviteForJoin fails and the whole join
    // is denied (first two-account test, 2026-12-15).
    // joinCode is transient: it tells the security rules which
    // invite authorizes this self-join, and is removed right after.
    try {
      await circleRef.update({
        'memberIds': FieldValue.arrayUnion([uid]),
        'joinCode': normalized,
        'modifiedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw StateError('Joining the circle was denied (${e.code}).');
    }
    try {
      await inviteRef.update({
        'status': 'used',
        'usedBy': uid,
        'usedAt': FieldValue.serverTimestamp(),
        'modifiedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw StateError(
        'You joined the circle, but marking the invitation used '
        'was denied (${e.code}).',
      );
    }
    try {
      await circleRef.update({
        'joinCode': FieldValue.delete(),
        'modifiedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // A leftover joinCode is harmless: the code is single-use
      // and already marked used.
    }
    return invite.origCircleName;
  }

  Future<void> removeMember(String circleId, String memberId) {
    return _db.collection(FirestorePaths.circles).doc(circleId).update({
      'memberIds': FieldValue.arrayRemove([memberId]),
      'adminIds': FieldValue.arrayRemove([memberId]),
      'modifiedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setAdmin(String circleId, String memberId, bool isAdmin) {
    return _db.collection(FirestorePaths.circles).doc(circleId).update({
      'adminIds': isAdmin
          ? FieldValue.arrayUnion([memberId])
          : FieldValue.arrayRemove([memberId]),
      'modifiedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> leaveCircle(String circleId, String uid) {
    return _db.collection(FirestorePaths.circles).doc(circleId).update({
      'memberIds': FieldValue.arrayRemove([uid]),
      'adminIds': FieldValue.arrayRemove([uid]),
      'modifiedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> renameCircle(String circleId, String name) {
    return _db.collection(FirestorePaths.circles).doc(circleId).update({
      'name': name.trim(),
      'modifiedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchSuggestions(
    String circleId,
  ) {
    return _db
        .collection(FirestorePaths.suggestions(circleId))
        .snapshots();
  }

  Future<void> addSuggestion({
    required String circleId,
    required String uid,
    required String suggesterName,
    required String email,
  }) {
    return _db.collection(FirestorePaths.suggestions(circleId)).doc().set({
      'emailLower': email.trim().toLowerCase(),
      'suggestedBy': uid,
      'origSuggesterName': suggesterName,
      'createdAt': FieldValue.serverTimestamp(),
      'modifiedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteSuggestion(String circleId, String suggestionId) {
    return _db
        .collection(FirestorePaths.suggestions(circleId))
        .doc(suggestionId)
        .delete();
  }

  /// A suggestion stays queued until an invite is actually
  /// created for that email (or it is deleted from the queue).
  Future<void> deleteSuggestionsForEmail(
    String circleId,
    String email,
  ) async {
    final snap = await _db
        .collection(FirestorePaths.suggestions(circleId))
        .where('emailLower', isEqualTo: email.trim().toLowerCase())
        .get();
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Future<void> deleteCircle(String circleId) {
    return _db.collection(FirestorePaths.circles).doc(circleId).delete();
  }
}

class ProfileRepository {
  ProfileRepository(this._db);

  final FirebaseFirestore _db;

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchProfile(String uid) {
    return _db.collection(FirestorePaths.users).doc(uid).snapshots();
  }

  Future<void> saveSettings(
    String uid, {
    required Map<String, String> dayPartTimes,
    required bool notificationsEnabled,
    required double commentFontSize,
    required int recencyThresholdHours,
    required String themeMode,
    required String defaultDayPart,
    required String scheduleMode,
    required bool autoScheduleQuickItems,
    required bool showIntro,
  }) {
    return _db.collection(FirestorePaths.users).doc(uid).set({
      'dayPartTimes': dayPartTimes,
      'notificationsEnabled': notificationsEnabled,
      'commentFontSize': commentFontSize,
      'recencyThresholdHours': recencyThresholdHours,
      'themeMode': themeMode,
      'defaultDayPart': defaultDayPart,
      'scheduleMode': scheduleMode,
      'autoScheduleQuickItems': autoScheduleQuickItems,
      'showIntro': showIntro,
      'modifiedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveScheduleMode(String uid, String scheduleMode) {
    return _db.collection(FirestorePaths.users).doc(uid).set({
      'scheduleMode': scheduleMode,
      'modifiedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// The one write path for a display name: the private profile and the
  /// public profile other members read. The public write is best-effort
  /// so a rules or network hiccup can never lock the user out; sign-in
  /// re-syncs it.
  Future<void> saveDisplayName(String uid, String displayName) async {
    final name = displayName.trim();
    await _db.collection(FirestorePaths.users).doc(uid).set({
      'displayName': name,
      'modifiedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    if (name.isEmpty) return;
    try {
      await _db.collection(FirestorePaths.publicProfiles).doc(uid).set({
        'displayName': name,
        'modifiedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Healed at next sign-in by AuthRepository.
    }
  }

  /// Record (or clear, with null) the user's profile photo URL on
  /// their public profile, where member cards read it.
  Future<void> savePhotoUrl(String uid, String? photoUrl) async {
    await _db.collection(FirestorePaths.publicProfiles).doc(uid).set({
      'photoUrl': photoUrl,
      'modifiedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Live profile photo URLs for the given users, from their public
  /// profiles. Emits a uid-to-URL map (missing when no photo).
  Stream<Map<String, String>> watchPhotos(Set<String> uids) {
    final ids = uids.where((id) => id.isNotEmpty).toList();
    if (ids.isEmpty) return Stream.value(const {});
    final chunks = <List<String>>[];
    for (var i = 0; i < ids.length; i += 30) {
      chunks.add(ids.sublist(i, i + 30 > ids.length ? ids.length : i + 30));
    }
    final latest = List<Map<String, String>>.filled(chunks.length, const {});
    late StreamController<Map<String, String>> controller;
    final subs = <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];
    controller = StreamController<Map<String, String>>(
      onListen: () {
        for (var i = 0; i < chunks.length; i++) {
          final index = i;
          subs.add(
            _db
                .collection(FirestorePaths.publicProfiles)
                .where(FieldPath.documentId, whereIn: chunks[index])
                .snapshots()
                .listen((snap) {
              latest[index] = {
                for (final doc in snap.docs)
                  if ((doc.data()['photoUrl'] as String?)?.isNotEmpty ?? false)
                    doc.id: doc.data()['photoUrl'] as String,
              };
              if (!controller.isClosed) {
                controller.add({for (final part in latest) ...part});
              }
            }, onError: controller.addError),
          );
        }
      },
      onCancel: () async {
        for (final sub in subs) {
          await sub.cancel();
        }
      },
    );
    return controller.stream;
  }

  /// Live display names for the given users, from their public profiles.
  /// Emits a uid-to-name map whenever any of them changes.
  Stream<Map<String, String>> watchNames(Set<String> uids) {
    final ids = uids.where((id) => id.isNotEmpty).toList();
    if (ids.isEmpty) return Stream.value(const {});
    final chunks = <List<String>>[];
    for (var i = 0; i < ids.length; i += 30) {
      chunks.add(ids.sublist(i, i + 30 > ids.length ? ids.length : i + 30));
    }
    final latest = List<Map<String, String>>.filled(chunks.length, const {});
    late StreamController<Map<String, String>> controller;
    final subs = <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];
    controller = StreamController<Map<String, String>>(
      onListen: () {
        for (var i = 0; i < chunks.length; i++) {
          final index = i;
          subs.add(
            _db
                .collection(FirestorePaths.publicProfiles)
                .where(FieldPath.documentId, whereIn: chunks[index])
                .snapshots()
                .listen((snap) {
              latest[index] = {
                for (final doc in snap.docs)
                  doc.id: doc.data()['displayName'] as String? ?? '',
              };
              if (!controller.isClosed) {
                controller.add({for (final part in latest) ...part});
              }
            }, onError: controller.addError),
          );
        }
      },
      onCancel: () async {
        for (final sub in subs) {
          await sub.cancel();
        }
      },
    );
    return controller.stream;
  }
}
