import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/firestore_paths.dart';
import '../theme/app_colors.dart';

/// Introduction shown when PrayAndShare opens while the INTRO
/// setting is on: eight screens, one idea each, modeled on the
/// WhereLog introduction. White pages, a drawn excerpt of the real
/// app in a 2px brand-purple frame on top, all-caps headline and
/// instructive text below, purple divider over a Back | dots | Next
/// band with Skip intro beneath. Leaving asks "Stop showing this
/// intro at app start up?" — Stop showing turns the setting off,
/// Keep showing leaves it on.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.uid, required this.onDone});

  final String uid;
  final VoidCallback onDone;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

const _ink = Color(0xFF1A1A1A);
const _inkSoft = Color(0xFF444444);
const _taglineGrey = Color(0xFF6B6B6B);

class _IntroScreenState extends State<IntroScreen> {
  final _controller = PageController();
  int _page = 0;
  static const _count = 8;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < _count - 1) {
      _controller.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut);
    } else {
      _leave();
    }
  }

  void _back() {
    if (_page > 0) {
      _controller.previousPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut);
    }
  }

  Future<void> _leave() async {
    final keep = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
        contentPadding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
        actionsPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('STOP SHOWING THIS INTRO AT APP START UP?',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Stop showing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Keep showing'),
          ),
        ],
      ),
    );
    if (keep == false) {
      try {
        await FirebaseFirestore.instance
            .collection(FirestorePaths.users)
            .doc(widget.uid)
            .update({'showIntro': false});
      } catch (_) {}
    }
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _count - 1;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: DefaultTextStyle(
                style: const TextStyle(color: _ink),
                child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: const [
                  _SplashPage(),
                  _TabsPage(),
                  _AddPage(),
                  _EventPage(),
                  _QuickCapturePage(),
                  _CirclesPage(),
                  _NotesPage(),
                  _ModesPage(),
                ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Divider(color: AppColors.brand, thickness: 2, height: 2),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      TextButton(
                        onPressed: _page > 0 ? _back : null,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.brand,
                          disabledForegroundColor: _taglineGrey,
                          minimumSize: const Size(0, 28),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Back'),
                      ),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_count, (i) {
                            final active = i == _page;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: active ? 16 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: active
                                    ? AppColors.brand
                                    : Colors.grey.shade400,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            );
                          }),
                        ),
                      ),
                      TextButton(
                        onPressed: _next,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.brand,
                          minimumSize: const Size(0, 28),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(isLast ? 'Get started' : 'Next'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _leave,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.brand,
                      minimumSize: const Size(0, 20),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Skip intro'),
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

class _MockFrame extends StatelessWidget {
  const _MockFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.green),
      ),
      padding: const EdgeInsets.all(4),
      child: child,
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
          fontSize: 16, fontWeight: FontWeight.w700, height: 1.0, color: _ink),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 14, height: 1.35, color: _inkSoft),
    );
  }
}

class _ContentPage extends StatelessWidget {
  const _ContentPage({
    required this.visual,
    required this.title,
    required this.body,
    this.title2,
    this.body2,
  });

  final Widget visual;
  final String title;
  final String body;
  final String? title2;
  final String? body2;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _MockFrame(child: visual),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: _Headline(title)),
                const SizedBox(height: 10),
                _Body(body),
                if (title2 != null && body2 != null) ...[
                  const SizedBox(height: 16),
                  Center(child: _Headline(title2!)),
                  const SizedBox(height: 10),
                  _Body(body2!),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SplashPage extends StatelessWidget {
  const _SplashPage();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          flex: 4,
          child: Center(
            child: Image.asset('assets/icon/prayandshare_icon.png',
                width: 170, height: 170),
          ),
        ),
        Expanded(
          flex: 5,
          child: Column(
            children: [
              const Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Strengthen your prayer life with',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: _taglineGrey,
                          fontWeight: FontWeight.w800,
                          fontSize: 24,
                          height: 1.25),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'PrayAndShare',
                      style: TextStyle(
                          color: AppColors.brand,
                          fontWeight: FontWeight.w900,
                          fontSize: 34),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Image.asset(
                  'assets/icon/solutionwise_icon_mobile_apps.PNG',
                  width: 260,
                  errorBuilder: (c, e, st) => const Text(
                    'SolutionWise',
                    style: TextStyle(
                        color: _taglineGrey,
                        fontWeight: FontWeight.w700,
                        fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TabsPage extends StatelessWidget {
  const _TabsPage();

  Widget _section(String label, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: AppColors.brand)),
          const SizedBox(height: 2),
          _Body(body),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _MockFrame(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 50,
                color: AppColors.brand,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    Image.asset('assets/icon/prayandshare_icon.png',
                        width: 44, height: 44),
                    const SizedBox(width: 8),
                    const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PrayAndShare',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15)),
                        Text('Daily Prayers',
                            style:
                                TextStyle(color: Colors.white, fontSize: 12)),
                      ],
                    ),
                    const Spacer(),
                    const Icon(Icons.add_circle_outline,
                        color: Colors.white, size: 26),
                  ],
                ),
              ),
              Container(
                height: 44,
                color: AppColors.brand,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    const Icon(Icons.today, color: Colors.white, size: 28),
                    Image.asset('assets/icon/praying_hands_white.png',
                        width: 28, height: 28),
                    const Icon(Icons.groups, color: Colors.white, size: 28),
                    const Icon(Icons.menu, color: Colors.white, size: 28),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                    child: _Headline('FOUR TABS\nFOR AN ACTIVE PRAYER LIFE')),
                const SizedBox(height: 10),
                _section('Daily Prayers',
                    'View your Prayer Items for today. Check them off. Review past or future daily prayer schedules.'),
                _section('Prayer Items',
                    'Three lists: 1) master list of your Prayer Items, 2) circle Prayer Items (Shared & Adopted), 3) archived (inactive) Prayer Items.'),
                _section('Prayer Circles',
                    'PrayAndShare groups you created or joined, with whom you share Prayer Items and Notes & Updates.'),
                _section('Menu Items', 'Support features: Profile, Settings, Help, About.'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AddPage extends StatelessWidget {
  const _AddPage();

  @override
  Widget build(BuildContext context) {
    return _ContentPage(
      visual: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Item Title',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text('Mom — recovery from surgery'),
          ),
          const SizedBox(height: 10),
          const Text('Schedule Days',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final d in ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.brand,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(d,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Text('Circle',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Expanded(child: Text('None (Private)')),
                Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ],
      ),
      title: 'ADD AND SCHEDULE\nA PRAYER ITEM',
      body:
          'Choose a title not easily confused with other titles. Optional: add extra details as a Note. Schedule the item by choosing days of the week to pray. If using With Times mode, add up to three times per day to pray. Unscheduled items are flagged in the master Prayer Items list, and a count of unscheduled items is displayed at the top of Daily Prayers.',
    );
  }
}

class _EventPage extends StatelessWidget {
  const _EventPage();

  @override
  Widget build(BuildContext context) {
    return _ContentPage(
      visual: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Event Prayer',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.green),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Expanded(child: Text('Dec 20, 2026  9:00 AM EST')),
                Icon(Icons.event, size: 14, color: Colors.grey),
              ],
            ),
          ),
        ],
      ),
      title: 'EVENT PRAYER\nSCHEDULE PRAYER FOR AN EVENT',
      body:
          'There will be times when you will want to pray at the time something important is occurring, such as surgery or a decision deadline. You schedule an Event Prayer by supplying the date and time of the event. If you share an Event Prayer and it is adopted by other users, its date and time will be translated to their time zone. Do not add days and times to Event Prayer schedule.',
    );
  }
}

class _QuickCapturePage extends StatelessWidget {
  const _QuickCapturePage();

  @override
  Widget build(BuildContext context) {
    return _ContentPage(
      visual: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Image.asset('assets/icon/prayandshare_icon.png',
                  width: 50, height: 50),
              const SizedBox(height: 4),
              const Text('Long\npress\napp\nicon',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: _inkSoft)),
            ],
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final label in [
                    'Add Prayer Item',
                    'Share Prayer Item',
                    'Add Event Prayer',
                    'Share Event Prayer',
                  ])
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        border: Border(
                            bottom:
                                BorderSide(color: Colors.grey.shade300)),
                      ),
                      child:
                          Text(label, style: const TextStyle(fontSize: 15)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      title: 'QUICK CAPTURE\nFROM YOUR HOME SCREEN',
      body:
          'With Quick Capture you can add a Prayer Item as soon as you know the need. Open your mobile device, find the PrayAndShare icon, and long-press it. A popup menu includes device options along with four Prayer Item Quick Capture options. The four options allow you to add regular or Event Prayer Items as either private or shared. Regular Prayer Items are not scheduled when added unless you have the Auto Schedule setting turned on. See Help for more details.',
    );
  }
}

class _CirclesPage extends StatelessWidget {
  const _CirclesPage();

  @override
  Widget build(BuildContext context) {
    return _ContentPage(
      visual: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 50,
            color: AppColors.brand,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                const Icon(Icons.arrow_back, color: Colors.white, size: 24),
                const SizedBox(width: 8),
                Image.asset('assets/icon/prayandshare_icon.png',
                    width: 44, height: 44),
                const SizedBox(width: 8),
                const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PrayAndShare',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15)),
                    Text('Prayer Circle',
                        style: TextStyle(color: Colors.white, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text('First Church Ladies',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _ink)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(
                child: Text('MEMBERS (6)',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                        color: _ink)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.brand,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('Invitations',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
      title: 'CREATE A CIRCLE\nTO PRAY AND SHARE',
      body:
          'You may create up to three circles from the Prayer Circles screen. The circles you create or join will be listed on this screen. Tap a circle to view its member list on the Prayer Circle screen. If you are the owner/creator or an admin for this circle, the screen will include the Invitations button. The owner/creator may also designate members as admin from this page. Tapping the Invitations button opens the Circle Invitations screen, from which circle invitations are sent and tracked.',
    );
  }
}

class _NotesPage extends StatelessWidget {
  const _NotesPage();

  Widget _note(String text, String meta, bool recent) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
              color: recent ? const Color(0xFF00C853) : AppColors.brand,
              width: 4),
          top: BorderSide(color: Colors.grey.shade300),
          right: BorderSide(color: Colors.grey.shade300),
          bottom: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: const TextStyle(color: _ink)),
          const SizedBox(height: 2),
          Text(meta,
              style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.bold, color: _inkSoft)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _ContentPage(
      visual: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _note('Surgery went well. Home Friday.', 'Shared • Laura • 2h', true),
          _note('Pray for her strength through recovery.', 'Private • Rudy • 1d',
              false),
        ],
      ),
      title: 'NOTES & UPDATES\nSHARING YOU CONTROL',
      body:
          'Every Prayer Item can have Notes & Updates that are always kept private (only visible to their author) with one exception. Notes & Updates added to Shared Prayer Items can have the default Private setting overridden by a deliberate selection of the Shared option.',
    );
  }
}

class _ModesPage extends StatelessWidget {
  const _ModesPage();

  @override
  Widget build(BuildContext context) {
    return _ContentPage(
      visual: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('SCHEDULING MODE',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1)),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Expanded(child: Text('With Times (by day & time)')),
                Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(color: AppColors.brand, thickness: 2, height: 2),
          ),
          Row(
            children: [
              const Expanded(
                child: Text('AUTO SCHEDULE',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1)),
              ),
              Switch(value: true, onChanged: (_) {}),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(color: AppColors.brand, thickness: 2, height: 2),
          ),
          const Text('DISPLAY MODE',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1)),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final (label, selected) in [
                ('Light', false),
                ('Dark', false),
                ('System', true),
              ])
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.brand : Colors.grey.shade300,
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: selected ? Colors.white : _ink,
                            fontSize: 12)),
                  ),
                ),
            ],
          ),
        ],
      ),
      title: 'SCHEDULING MODE\nAND OTHER SETTINGS',
      body:
          'There are two scheduling options: Simple - days only or With Times - up to 3 times per day. Times preserved when switching between these options. Turning on the Auto Schedule causes Home Screen shortcuts to use defaults to schedule Prayer Items. Display Mode setting allows override of system setting.',
    );
  }
}
