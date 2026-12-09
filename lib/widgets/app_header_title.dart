import 'package:flutter/material.dart';

/// Two-line app header: the app name over the selected tab name.
/// Sized to fit the standard AppBar height without making the
/// purple header background taller.
class AppHeaderTitle extends StatelessWidget {
  const AppHeaderTitle({super.key, required this.tabLabel});

  final String tabLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PrayAndShare',
          maxLines: 1,
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.bold,
            height: 1.05,
          ),
        ),
        Text(
          tabLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            height: 1.05,
          ),
        ),
      ],
    );
  }
}
