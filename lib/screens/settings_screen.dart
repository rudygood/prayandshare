import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/repositories.dart';
import '../models/day_part.dart';
import '../models/schedule_mode.dart';
import '../theme/app_text.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.uid});

  final String uid;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double _fontSize = 16;
  int _recency = 48;
  ThemeMode _themeMode = ThemeMode.system;
  Map<DayPart, TimeOfDay> _dayPartTimes = Map.from(defaultDayPartTimes);
  DayPart _defaultDayPart = DayPart.morning;
  ScheduleMode _scheduleMode = ScheduleMode.timed;
  bool _notifications = false;
  bool _autoScheduleQuick = false;
  bool _loaded = false;

  Future<void> _save() async {
    await ProfileRepository(FirebaseFirestore.instance).saveSettings(
      widget.uid,
      dayPartTimes: {
        for (final entry in _dayPartTimes.entries)
          entry.key.name: '${entry.value.hour}:${entry.value.minute.toString().padLeft(2, '0')}',
      },
      notificationsEnabled: _notifications,
      commentFontSize: _fontSize,
      recencyThresholdHours: _recency,
      themeMode: _themeMode.name,
      defaultDayPart: _defaultDayPart.name,
      scheduleMode: _scheduleMode.name,
      autoScheduleQuickItems: _autoScheduleQuick,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        title: const Text('Settings', style: AppText.appBarTitle),
        backgroundColor: theme.colorScheme.primary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: ProfileRepository(FirebaseFirestore.instance).watchProfile(widget.uid),
        builder: (context, snapshot) {
          if (snapshot.hasData && !_loaded) {
            final data = snapshot.data!.data() ?? {};
            _fontSize = (data['commentFontSize'] as num?)?.toDouble() ?? 16;
            _recency = data['recencyThresholdHours'] as int? ?? 48;
            _themeMode = ThemeMode.values.firstWhere(
              (value) => value.name == data['themeMode'],
              orElse: () => ThemeMode.system,
            );
            _dayPartTimes = dayPartTimesFrom(data);
            _defaultDayPart = defaultDayPartFrom(data);
            _scheduleMode = scheduleModeFrom(data) ?? ScheduleMode.timed;
            _notifications = data['notificationsEnabled'] as bool? ?? false;
            _autoScheduleQuick =
                data['autoScheduleQuickItems'] as bool? ?? false;
            _loaded = true;
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Message Text Size', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('${_fontSize.toInt()}px', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
                const SizedBox(height: 8),
                Slider(
                  value: _fontSize,
                  min: 12,
                  max: 24,
                  divisions: 12,
                  activeColor: theme.colorScheme.primary,
                  inactiveColor: theme.colorScheme.secondary,
                  onChanged: (value) {
                    setState(() => _fontSize = value);
                    _save();
                  },
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'This text size applies to Notes/Updates messages.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: _fontSize),
                  ),
                ),
                const SizedBox(height: 32),
                const Text('Recency Threshold',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                DropdownButtonFormField<int>(
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                  value: [24, 48, 72].contains(_recency) ? _recency : 48,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _recency = value);
                      _save();
                    }
                  },
                  items: [24, 48, 72]
                      .map((value) =>
                          DropdownMenuItem(value: value, child: Text('$value hours')))
                      .toList(),
                ),
                const SizedBox(height: 12),
                const Center(
                  child: Text(
                    'Highlights items updated within this timeframe.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.blueGrey, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 32),
                const Text('Dark / Light Mode', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                      ),
                    ],
                    selected: {_themeMode},
                    onSelectionChanged: (selection) {
                      setState(() => _themeMode = selection.first);
                      _save();
                    },
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: theme.colorScheme.primary,
                      selectedForegroundColor: Colors.white,
                      textStyle: const TextStyle(fontSize: 12),
                      iconSize: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                const Text('Scheduling Mode',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                DropdownButtonFormField<ScheduleMode>(
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                  value: _scheduleMode,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _scheduleMode = value);
                      _save();
                    }
                  },
                  items: ScheduleMode.values
                      .map((mode) =>
                          DropdownMenuItem(value: mode, child: Text(mode.label)))
                      .toList(),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Simple scheduling specifies what days to pray '
                  'for an item. With Times scheduling specifies days and '
                  'up to 3 different times on those days. If you '
                  'switch to Simple scheduling your times are '
                  'preserved in case you switch back to With Times '
                  'scheduling.',
                  style: TextStyle(fontSize: 14, color: Colors.blueGrey),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: Text('Auto Schedule',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                    Switch(
                      value: _autoScheduleQuick,
                      onChanged: (value) {
                        setState(() => _autoScheduleQuick = value);
                        _save();
                      },
                    ),
                  ],
                ),
                const Text(
                    'Use default schedule times to automatically schedule '
                    'Prayer Items added with Home Screen shortcut.'),
                if (_scheduleMode == ScheduleMode.timed) ...[
                const SizedBox(height: 32),
                const Text('Prayer Times', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                for (final part in [DayPart.morning, DayPart.midday, DayPart.evening, DayPart.night])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(part.label),
                    trailing: Text(formatTimeOfDay(_dayPartTimes[part] ?? defaultDayPartTimes[part]!)),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _dayPartTimes[part] ?? defaultDayPartTimes[part]!,
                          );
                      if (picked != null) {
                        setState(() => _dayPartTimes[part] = picked);
                        _save();
                      }
                    },
                  ),
                const SizedBox(height: 12),
                const Text('Default Prayer Time',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                DropdownButtonFormField<DayPart>(
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                  value: _defaultDayPart,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _defaultDayPart = value);
                      _save();
                    }
                  },
                  items: [DayPart.morning, DayPart.midday, DayPart.evening, DayPart.night]
                      .map((part) => DropdownMenuItem(value: part, child: Text(part.label)))
                      .toList(),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Filled in when you choose the first schedule day for an item.',
                  style: TextStyle(fontSize: 14, color: Colors.blueGrey),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Prayer-time notifications'),
                  value: _notifications,
                  onChanged: (value) {
                    setState(() => _notifications = value);
                    _save();
                  },
                ),
                ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
