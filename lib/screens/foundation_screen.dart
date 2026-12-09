import 'package:flutter/material.dart';

import '../theme/app_text.dart';
import '../version.dart';

class FoundationScreen extends StatelessWidget {
  const FoundationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PrayAndShare')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pray + Share', style: AppText.title),
            const SizedBox(height: 12),
            const Text(
              'Foundation build. Firebase setup and sign-in are the next batch.',
              style: AppText.body,
            ),
            const SizedBox(height: 24),
            Text(versionStamp, style: AppText.small),
          ],
        ),
      ),
    );
  }
}
