import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/repositories.dart';
import '../models/day_part.dart';
import '../models/schedule_mode.dart';
import '../services/quick_action_service.dart';
import '../widgets/quick_add_sheet.dart';
import '../models/prayer_models.dart';
import 'circles_screen.dart';
import 'daily_screen.dart';
import 'intro_screen.dart';
import 'invite_code_screen.dart';
import 'mode_choice_screen.dart';
import 'more_menu_screen.dart';
import 'name_entry_screen.dart';
import 'settings_screen.dart';
import 'topics_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.uid,
    required this.email,
    required this.displayName,
    required this.onSignOut,
    required this.onDeleteAccount,
  });

  final String uid;
  final String email;
  final String displayName;
  final Future<void> Function() onSignOut;
  final Future<void> Function(String password) onDeleteAccount;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  int _itemsResetKey = 0;
  String _authorName = '';
  bool _quickAddShowing = false;
  bool _showInviteStep = false;
  bool _introDone = false;
  List<PrayerCircle> _circles = const [];
  String? _lastShareCircleId;
  bool _autoScheduleQuick = false;
  bool _simpleMode = false;
  DayPart _defaultDayPart = DayPart.morning;

  @override
  void initState() {
    super.initState();
    QuickActionService.pendingAdd.addListener(_maybeShowQuickAdd);
    QuickActionService.pendingShare.addListener(_maybeShowQuickAdd);
    QuickActionService.pendingEvent.addListener(_maybeShowQuickAdd);
    QuickActionService.pendingShareEvent.addListener(_maybeShowQuickAdd);
  }

  @override
  void dispose() {
    QuickActionService.pendingAdd.removeListener(_maybeShowQuickAdd);
    QuickActionService.pendingShare.removeListener(_maybeShowQuickAdd);
    QuickActionService.pendingEvent.removeListener(_maybeShowQuickAdd);
    QuickActionService.pendingShareEvent.removeListener(_maybeShowQuickAdd);
    super.dispose();
  }

  /// Consume a long-press "Add Prayer Item" shortcut once the user is
  /// signed in and the profile name is known. Normal launches never
  /// set the flag, so normal activity is untouched.
  void _maybeShowQuickAdd() {
    final share = QuickActionService.pendingShare.value ||
        QuickActionService.pendingShareEvent.value;
    final event = QuickActionService.pendingEvent.value ||
        QuickActionService.pendingShareEvent.value;
    if ((!QuickActionService.pendingAdd.value && !share && !event) ||
        _quickAddShowing ||
        _authorName.isEmpty ||
        !mounted) {
      return;
    }
    QuickActionService.pendingAdd.value = false;
    QuickActionService.pendingShare.value = false;
    QuickActionService.pendingEvent.value = false;
    QuickActionService.pendingShareEvent.value = false;
    _quickAddShowing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _quickAddShowing = false;
        return;
      }
      final savedUnscheduled = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (context) => QuickAddSheet(
          uid: widget.uid,
          authorName: _authorName,
          shareMode: share,
          eventMode: event,
          autoSchedule: _autoScheduleQuick,
          simpleMode: _simpleMode,
          defaultDayPart: _defaultDayPart,
          circles: _circles,
          lastShareCircleId: _lastShareCircleId,
        ),
      );
      _quickAddShowing = false;
      if (savedUnscheduled == true && mounted) {
        final goSettings = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
            contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
            actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            content: const Text(
                'Saved without a schedule — Auto Schedule is off in Settings.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('SETTINGS'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        if (goSettings == true && mounted) {
          await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => SettingsScreen(uid: widget.uid)),
          );
        }
      }
    });
  }
  String _namesKey = '';
  Stream<Map<String, String>>? _namesStream;
  String? _photosKey;
  Stream<Map<String, String>>? _photosStream;

  /// Live display names for me and my circle members, memoized so the
  /// stream is only rebuilt when the member set actually changes.
  Stream<Map<String, String>> _watchNames(
    FirebaseFirestore db,
    List<PrayerCircle> circles,
  ) {
    final uids = <String>{
      widget.uid,
      for (final circle in circles) ...circle.memberIds,
    };
    final key = (uids.toList()..sort()).join(',');
    if (key != _namesKey || _namesStream == null) {
      _namesKey = key;
      _namesStream = ProfileRepository(db).watchNames(uids);
    }
    return _namesStream!;
  }

  Stream<Map<String, String>> _watchPhotos(
    FirebaseFirestore db,
    List<PrayerCircle> circles,
  ) {
    final uids = <String>{
      widget.uid,
      for (final circle in circles) ...circle.memberIds,
    };
    final key = (uids.toList()..sort()).join(',');
    if (key != _photosKey || _photosStream == null) {
      _photosKey = key;
      _photosStream = ProfileRepository(db).watchPhotos(uids);
    }
    return _photosStream!;
  }

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: ProfileRepository(db).watchProfile(widget.uid),
      builder: (context, profileSnapshot) {
        if (!profileSnapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final profile = profileSnapshot.data?.data() ?? {};
        final profileName = profile['displayName'] as String?;
        final authorName = (profileName != null && profileName.isNotEmpty)
            ? profileName
            : widget.displayName;
        if (authorName.isEmpty) {
          return NameEntryScreen(uid: widget.uid);
        }
        final scheduleMode = scheduleModeFrom(profile);
        if (scheduleMode == null) {
          return ModeChoiceScreen(
            uid: widget.uid,
            onChosen: () => _showInviteStep = true,
          );
        }
        if (!_introDone && profile['showIntro'] == true) {
          return IntroScreen(uid: widget.uid, onDone: () => setState(() => _introDone = true));
        }
        if (_showInviteStep) {
          return InviteCodeScreen(
            uid: widget.uid,
            email: widget.email,
            onDone: () => setState(() => _showInviteStep = false),
          );
        }
        final simpleMode = scheduleMode == ScheduleMode.simple;
        _authorName = authorName;
        _lastShareCircleId = profile['lastShareCircleId'] as String?;
        _autoScheduleQuick =
            profile['autoScheduleQuickItems'] as bool? ?? false;
        _simpleMode = simpleMode;
        _defaultDayPart = defaultDayPartFrom(profile);
        _maybeShowQuickAdd();
        final dayPartTimes = dayPartTimesFrom(profile);
        final defaultDayPart = defaultDayPartFrom(profile);
        final recency = profile['recencyThresholdHours'] as int? ?? 48;
        final commentFontSize = (profile['commentFontSize'] as num?)?.toDouble() ?? 16;
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: CircleRepository(db).watchCircles(widget.uid),
          builder: (context, circleSnapshot) {
            final circles = (circleSnapshot.data?.docs ?? []).map((doc) {
              final data = doc.data();
              return PrayerCircle(
                id: doc.id,
                name: data['name'] as String? ?? '',
                ownerId: data['ownerId'] as String? ?? '',
                memberIds: (data['memberIds'] as List<dynamic>? ?? []).map((e) => e as String).toList(),
                adminIds: (data['adminIds'] as List<dynamic>? ?? []).map((e) => e as String).toList(),
              );
            }).toList();
            _circles = circles;
            return StreamBuilder<Map<String, String>>(
              stream: _watchNames(db, circles),
              builder: (context, namesSnapshot) {
                final names = namesSnapshot.data ?? const <String, String>{};
                return StreamBuilder<Map<String, String>>(
                  stream: _watchPhotos(db, circles),
                  builder: (context, photosSnapshot) {
                    final photos =
                        photosSnapshot.data ?? const <String, String>{};
                final screens = [
                  DailyScreen(
                    uid: widget.uid,
                    authorName: authorName,
                    names: names,
                    circles: circles,
                    dayPartTimes: dayPartTimes,
                    defaultDayPart: defaultDayPart,
                    simpleMode: simpleMode,
                    recencyThresholdHours: recency,
                    commentFontSize: commentFontSize,
                    onOpenItems: () => setState(() {
                      _currentIndex = 1;
                      _itemsResetKey++;
                    }),
                  ),
                  ItemsScreen(
                    key: ValueKey(_itemsResetKey),
                    uid: widget.uid,
                    authorName: authorName,
                    names: names,
                    circles: circles,
                    dayPartTimes: dayPartTimes,
                    defaultDayPart: defaultDayPart,
                    simpleMode: simpleMode,
                    recencyThresholdHours: recency,
                    commentFontSize: commentFontSize,
                  ),
                  CirclesScreen(uid: widget.uid, authorName: authorName, names: names, photos: photos, email: widget.email),
                  MoreMenuScreen(
                    uid: widget.uid,
                    email: widget.email,
                    displayName: authorName,
                    onSignOut: widget.onSignOut,
                    onDeleteAccount: widget.onDeleteAccount,
                  ),
                ];
                    return Scaffold(
              body: screens[_currentIndex],
              bottomNavigationBar: NavigationBar(
                height: 44,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
                selectedIndex: _currentIndex,
                onDestinationSelected: (index) => setState(() => _currentIndex = index),
                destinations: [
                  NavigationDestination(icon: Icon(Icons.checklist), label: 'Daily Prayers'),
                  NavigationDestination(
                    icon: Image.asset(
                      'assets/icon/praying_hands_white.png',
                      width: 32,
                      height: 32,
                    ),
                    selectedIcon: Image.asset(
                      'assets/icon/praying_hands_purple.png',
                      width: 32,
                      height: 32,
                    ),
                    label: 'Prayer Items',
                  ),
                  NavigationDestination(icon: Icon(Icons.groups), label: 'Prayer Circles'),
                  NavigationDestination(icon: Icon(Icons.menu_rounded), label: 'Menu Items'),
                ],
              ),
                );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}
