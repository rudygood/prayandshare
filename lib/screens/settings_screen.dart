import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/repositories.dart';
import '../models/day_part.dart';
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
  bool _notifications = false;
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
            _notifications = data['notificationsEnabled'] as bool? ?? false;
            _loaded = true;
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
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
                    'This text size applies to Notes/Updates messages and Chat messages.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: _fontSize),
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Recency Threshold', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: [24, 48, 72].contains(_recency) ? _recency : 48,
                          icon: const Icon(Icons.arrow_drop_down),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _recency = value);
                              _save();
                            }
                          },
                          items: [24, 48, 72]
                              .map((value) => DropdownMenuItem(value: value, child: Text('$value hours')))
                              .toList(),
                        ),
                      ),
                    ),
                  ],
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
                const Text('App Theme Mode', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                        icon: Icon(Icons.settings_suggest_outlined),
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
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                const Text('Prayer Times', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                for (final part in [DayPart.morning, DayPart.midday, DayPart.evening, DayPart.night])
                  ListTile(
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Default Prayer Time',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<DayPart>(
                          value: _defaultDayPart,
                          icon: const Icon(Icons.arrow_drop_down),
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
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Filled in when you choose the first schedule day for an item.',
                  style: TextStyle(fontSize: 14, color: Colors.blueGrey),
                ),
                SwitchListTile(
                  title: const Text('Prayer-time notifications'),
                  value: _notifications,
                  onChanged: (value) {
                    setState(() => _notifications = value);
                    _save();
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
