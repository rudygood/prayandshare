import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/repositories.dart';
import '../models/schedule_mode.dart';
import '../theme/app_colors.dart';

/// First-launch choice: schedule by day only, or by day and time.
/// Shown until the user picks; the choice is saved on the profile
/// and can be changed later in Settings.
class ModeChoiceScreen extends StatefulWidget {
  const ModeChoiceScreen({super.key, required this.uid, this.onChosen});

  final String uid;
  final VoidCallback? onChosen;

  @override
  State<ModeChoiceScreen> createState() => _ModeChoiceScreenState();
}

class _ModeChoiceScreenState extends State<ModeChoiceScreen> {
  bool _saving = false;

  Future<void> _choose(ScheduleMode mode) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ProfileRepository(FirebaseFirestore.instance)
          .saveScheduleMode(widget.uid, mode.name);
      widget.onChosen?.call();
      // The profile stream rebuilds the home screen; the invite-code
      // step follows for first-launch users.
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save. Please try again.')),
        );
      }
    }
  }

  Widget _choice({
    required IconData icon,
    required String title,
    required String body,
    required ScheduleMode mode,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: InkWell(
        onTap: _saving ? null : () => _choose(mode),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 32, color: AppColors.brand),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(body, style: const TextStyle(fontSize: 14)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 24, 6, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset('assets/icon/prayandshare_icon.png',
                        width: 72, height: 72),
                    const SizedBox(height: 16),
                    const Text('How do you want to schedule your prayers?',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text(
                      'You can change this later in Settings. Either '
                      'way you get the daily checklist, unscheduled '
                      'items, and Event Prayer with its date and time.',
                      style: TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _choice(
                icon: Icons.calendar_month,
                title: 'Simple — By day',
                body: 'Choose the days for each prayer item and pray '
                    'through the day\'s list, checking each one off. '
                    'Simple and uncluttered.',
                mode: ScheduleMode.simple,
              ),
              _choice(
                icon: Icons.schedule,
                title: 'With Times — By day & time',
                body: 'Also set up to three prayer times a day — '
                    'Morning, Midday, Evening, Night — and Daily '
                    'Prayers groups your list by time.',
                mode: ScheduleMode.timed,
              ),
              if (_saving)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
