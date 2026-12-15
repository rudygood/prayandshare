import 'package:flutter/material.dart';

import '../theme/app_text.dart';
import '../version.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        title: const Text('About PrayAndShare', style: AppText.appBarTitle),
        backgroundColor: theme.colorScheme.tertiary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('PrayAndShare', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text(versionStamp, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            const Text(
              'A prayer list for standalone use and shared prayer circles, with comments linked to prayer requests.',
              style: TextStyle(fontSize: 16),
            ),
            ],
          ),
        ),
      ),
    );
  }
}
