import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Introduction shown when PrayAndShare opens, when the INTRO
/// setting is on. One page per idea, Next through, Done at the end.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _pages = [
    ('Welcome to PrayAndShare',
        'Keep your prayer items organized, pray through them each day, '
            'and share requests with a prayer circle you trust.'),
    ('Daily Prayers',
        'Your Daily Prayers list shows what to pray for today. '
            'Tap the circle beside an item when you have prayed for it.'),
    ('Prayer Items',
        'Add items private or shared, scheduled by day or by day and '
            'time, or as an Event Prayer for a specific date and time.'),
    ('Prayer Circles',
        'Invite people by email to a circle. Shared items appear for '
            'members to adopt with their own schedules. Notes can be '
            'private to you or shared with the circle.'),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset('assets/icon/prayandshare_icon.png',
                          width: 96, height: 96),
                      const SizedBox(height: 24),
                      Text(_pages[i].$1,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Text(_pages[i].$2,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16)),
                    ],
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == _page
                          ? AppColors.brand
                          : Colors.grey.shade400,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Row(
                children: [
                  if (!last)
                    TextButton(
                        onPressed: widget.onDone, child: const Text('SKIP')),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: last
                        ? widget.onDone
                        : () => _controller.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut),
                    child: Text(last ? 'DONE' : 'NEXT'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
