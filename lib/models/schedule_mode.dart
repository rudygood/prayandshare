/// How the user schedules prayer items, chosen at first launch and
/// changeable in Settings.
///
/// [simple] schedules by day only: pick the days, pray through the
/// list, check each item off once. [timed] adds up to three prayer
/// times a day (Morning/Midday/Evening/Night or a clock time).
/// Event Prayer keeps its date and time in both modes. Stored times
/// are kept when switching to simple, so switching back restores them.
enum ScheduleMode { simple, timed }

extension ScheduleModeLabel on ScheduleMode {
  String get label => switch (this) {
        ScheduleMode.simple => 'Simple (by day)',
        ScheduleMode.timed => 'With Times (by day and time)',
      };
}

/// The saved mode, or null when the user has not chosen yet — the
/// home screen shows the first-launch choice in that case.
ScheduleMode? scheduleModeFrom(Map<String, dynamic> profile) {
  return switch (profile['scheduleMode']) {
    'simple' => ScheduleMode.simple,
    'timed' => ScheduleMode.timed,
    _ => null,
  };
}
