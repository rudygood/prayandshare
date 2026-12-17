import 'package:flutter/foundation.dart';
import 'package:quick_actions/quick_actions.dart';

/// Home-screen long-press shortcut: one action, "Add Prayer Item".
///
/// A normal icon tap never touches this. Tapping the shortcut sets
/// [pendingAdd]; the home screen consumes it once, when the user is
/// signed in and the profile is loaded, and shows the quick-entry
/// sheet. Signed out, it simply stays pending behind the sign-in
/// screen and no item is created half-way.
class QuickActionService {
  QuickActionService._();

  static const String addItemType = 'add_prayer_item';
  static const String shareItemType = 'share_prayer_item';
  static const String eventItemType = 'event_prayer_item';
  static const String shareEventItemType = 'share_event_prayer_item';

  static final ValueNotifier<bool> pendingAdd = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> pendingShare = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> pendingEvent = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> pendingShareEvent =
      ValueNotifier<bool>(false);

  static bool _initialized = false;

  static void initialize() {
    if (_initialized) return;
    _initialized = true;
    const quickActions = QuickActions();
    quickActions.initialize((String shortcutType) {
      if (shortcutType == addItemType) {
        pendingAdd.value = true;
      } else if (shortcutType == shareItemType) {
        pendingShare.value = true;
      } else if (shortcutType == eventItemType) {
        pendingEvent.value = true;
      } else if (shortcutType == shareEventItemType) {
        pendingShareEvent.value = true;
      }
    });
    quickActions.setShortcutItems(<ShortcutItem>[
      const ShortcutItem(
        type: addItemType,
        localizedTitle: 'Add Prayer Item',
      ),
      const ShortcutItem(
        type: shareItemType,
        localizedTitle: 'Share Prayer Item',
      ),
      const ShortcutItem(
        type: eventItemType,
        localizedTitle: 'Add Event Prayer',
      ),
      const ShortcutItem(
        type: shareEventItemType,
        localizedTitle: 'Share Event Prayer',
      ),
    ]);
  }
}
