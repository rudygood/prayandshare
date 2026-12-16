import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/app_header_title.dart';

/// Help page: a how-to guide for PrayAndShare, modeled on the
/// WhereLog Help page. Written to be read top to bottom once, then
/// dipped into by section through the contents drawer (list button
/// at the lower right, or drag in from the right edge).
///
/// The body is a SingleChildScrollView with a Column so every
/// section is built eagerly and its key always has a context for
/// the contents jump; a full-viewport spacer at the end lets the
/// last sections scroll to the top. Prose is 13px, 6px outside and
/// 6px inside, following the app's spacing convention.
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  static const List<String> _sectionTitles = [
    'WHAT IS PRAYANDSHARE?',
    'MAIN PAGE - FOUR TABS',
    'DAILY PRAYERS',
    'ADDING A PRAYER ITEM',
    'SCHEDULING',
    'PRAYER ITEMS',
    'NOTES & UPDATES',
    'PRAYER CIRCLES',
    'INVITING AND JOINING',
    'ADOPTING SHARED ITEMS',
    'SHARING AND PRIVACY',
    'ARCHIVING AND DELETING',
    'SETTINGS',
    'GETTING HELP',
  ];

  final List<GlobalKey> _sectionKeys =
      List.generate(_sectionTitles.length, (_) => GlobalKey());

  void _jumpTo(int index) {
    final target = _sectionKeys[index].currentContext;
    Navigator.of(context).pop();
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        alignment: 0.0,
      );
    }
  }

  Widget _section(int index, String body) {
    const prosePad = EdgeInsets.symmetric(horizontal: 6);
    return Container(
      key: _sectionKeys[index],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: prosePad,
            child: index == 0
                ? Row(
                    children: [
                      Text(
                        _sectionTitles[index],
                        style: AppText.sectionLabel.copyWith(fontSize: 13),
                      ),
                      const SizedBox(width: 8),
                      Image.asset(
                        'assets/icon/prayandshare_icon.png',
                        width: 20,
                        height: 20,
                      ),
                    ],
                  )
                : Text(
                    _sectionTitles[index],
                    style: AppText.sectionLabel.copyWith(fontSize: 13),
                  ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: prosePad,
            child: Text(body, style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Divider(height: 1, thickness: 1, color: AppColors.brand),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const AppHeaderTitle(tabLabel: 'Help'),
        backgroundColor: theme.colorScheme.tertiary,
      ),
      endDrawer: Drawer(
        width: MediaQuery.of(context).size.width * 0.78,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Contents',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  children: [
                    for (int i = 0; i < _sectionTitles.length; i++)
                      ListTile(
                        dense: true,
                        visualDensity:
                            const VisualDensity(horizontal: 0, vertical: -3),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 0,
                        ),
                        title: Text(
                          _sectionTitles[i],
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onTap: () => _jumpTo(i),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
        backgroundColor: AppColors.brand,
        child: const Icon(Icons.list, color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(6, 16, 6, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _section(
              0,
              'PrayAndShare is a prayer list you can use on your own, '
              'or share with a small prayer circle. It keeps the '
              'requests you are praying for, the days and times you '
              'pray for them, and the notes and updates that gather '
              'around each request as answers come.\n'
              'Used alone, it is a private prayer list with a daily '
              'schedule. Used with a circle, members share requests '
              'with each other, adopt the ones they will pray for, '
              'and keep each other posted through notes on the '
              'request itself. There is no general chat: every '
              'comment stays attached to the prayer request it '
              'belongs to.',
            ),
            _divider(),
            _section(
              1,
              'The main page has four tabs, shown as icons along '
              'the bottom. Daily Prayers is your list for the day. '
              'Prayer Items is where requests are added and managed. '
              'Prayer Circles is where your circles and their '
              'members are managed. Menu Items holds your Profile, '
              'Settings, Help, About, and Logout.\n'
              'The name of the tab you are on appears at the top of '
              'the screen, under PrayAndShare.',
            ),
            _divider(),
            _section(
              2,
              'Daily Prayers shows the items scheduled for the day. '
              'With prayer times set they are grouped by prayer '
              'time; in Simple mode they are one checklist. The date strip near the top '
              'lets you look at other days; each date shows how '
              'many of that day\'s items you have checked off.\n'
              'Tap the circle beside an item to check it off as '
              'prayed for. Tap the item itself to open its notes. '
              'An item with a bright green edge has been updated '
              'recently; the purple edge marks a shared item. '
              'Shared items name their circle; private items say '
              'Private.',
            ),
            _divider(),
            _section(
              3,
              'Tap the + button on Prayer Items (or Daily Prayers) '
              'to open New Prayer Item. Give the item a title, and '
              'if you wish an initial note with the details. Then '
              'set its schedule, and finally choose a Circle at the '
              'bottom if you want to share it. The Circle choice '
              'starts at None (Private), so nothing is shared '
              'unless you choose a circle.\n'
              'Tap the check mark at the top to save. An item needs '
              'a title. It may be saved without a schedule: leave '
              'the schedule days empty and it appears in My Items '
              'marked "Not scheduled" until you open it and give '
              'it schedule days. It will not appear in Daily '
              'Prayers while it is not scheduled. With prayer '
              'times set, choosing the first schedule day fills '
              'in your Default Prayer Time from Settings.\n'
              'For a quick capture, long-press the PrayAndShare '
              'icon on your home screen and tap Add Prayer Item: '
              'enter a title and an optional note, and the item '
              'is saved private and not scheduled. While any '
              'items are not scheduled, Daily Prayers shows the '
              'praying hands at the top with an amber count; '
              'tap it to open My Items and schedule them.',
            ),
            _divider(),
            _section(
              4,
              'Schedule Days chooses which days of the week the '
              'item appears. Set All and Clear All are shortcuts. '
              'In Simple mode a new item starts with every day '
              'set; clear days you do not want, or Clear All to '
              'leave it not scheduled. '
              'Date Range limits the item to a span of dates; '
              'either end can be left open.\n'
              'When you first launch PrayAndShare you choose a '
              'Scheduling Mode, and you can change it in Settings: '
              'Simple schedules items on chosen days only, while '
              'With Time adds Daily Prayer Times — up to '
              'three times a day, chosen by part of day (Morning, '
              'Midday, Evening, Night) or a specific clock time. '
              'The parts of day use the times you set in Settings, '
              'so your whole list follows your own rhythm. Your '
              'stored times are kept if you switch modes.\n'
              'Event Prayer is for a one-time occasion in either '
              'mode: set its date and time, and the item is '
              'scheduled for that moment instead of a repeating '
              'pattern. The time is shown in each person\'s own '
              'time zone.',
            ),
            _divider(),
            _section(
              5,
              'Prayer Items has three lists. My Items holds '
              'everything in your own schedule, private and '
              'adopted. Circle Items holds what your circles have '
              'shared, grouped into Shared (not yet adopted by '
              'you) and Adopted (already in your schedule). '
              'Archived holds items you have put away.\n'
              'Swipe a card to the left, or tap the arrow at its '
              'right edge, to reveal its actions: notes and '
              'archive on active items, delete and unarchive on '
              'archived ones. Tapping a card in My Items opens it '
              'for editing; tapping a Circle Items card opens its '
              'notes, or the adoption form if you have not adopted '
              'it yet. The magnifying glass searches titles, '
              'authors, and circles.',
            ),
            _divider(),
            _section(
              6,
              'Every item carries its own notes. Tap an item in '
              'Daily Prayers, or the notes action on its card, to '
              'open Notes & Updates. The + button adds a note.\n'
              'Each note is either Private, seen only by you, or '
              'Shared, seen by the circle. A new note starts out '
              'Private; sharing a note is always a deliberate '
              'choice. Notes on a private item are always private. '
              'Tap your own note to edit it. Swipe it left, or '
              'tap the arrow at its right edge, to reveal the '
              'delete icon.',
            ),
            _divider(),
            _section(
              7,
              'A prayer circle is a small group who share requests '
              'with each other. Tap the + button on Prayer Circles '
              'to create one; you may create up to three circles, '
              'and you may join circles others create.\n'
              'Tapping a circle opens its page: the members, each '
              'shown as Owner, Admin, or Member. The owner can '
              'make or remove admins, remove members, and delete '
              'the circle. Admins help run membership, including '
              'invitations. Any member except the owner can leave. '
              'Only members can see what is shared with a circle.',
            ),
            _divider(),
            _section(
              8,
              'Invitations are tied to one email address. On the '
              'circle page, the owner and admins tap Invitations, '
              'enter the person\'s email, and create an invite '
              'code. Tap Email Invitation to send it from your '
              'own mail app, or copy the code and send it '
              'yourself, for example by text. The code works once '
              'and expires in 10 days, and it only works for the '
              'person signed in to PrayAndShare with that verified '
              'email — so if they already have PrayAndShare, use '
              'their sign-in email. A new user can enter the code '
              'during first launch, right after choosing a '
              'Scheduling Mode. Pending invitations can be '
              'reviewed and revoked on the Pending tab.\n'
              'To join, tap the people button on Prayer Circles '
              'and enter the code from your invitation. The app '
              'names the circle you joined, and its shared items '
              'then appear under Circle Items.',
            ),
            _divider(),
            _section(
              9,
              'A shared item enters your schedule only when you '
              'adopt it. In Circle Items, tap a Shared item to '
              'open Adopt Item, set your own days and prayer '
              'times, and save. The author\'s suggested time is '
              'shown as a suggestion, translated to your prayer '
              'times; your schedule is always your own.\n'
              'Adoption does not copy the item. There is one item '
              'with one list of notes, so updates reach everyone '
              'praying for it. Your personalization lives in your '
              'schedule and your private notes.',
            ),
            _divider(),
            _section(
              10,
              'The Circle dropdown at the bottom of Edit Prayer '
              'Item controls sharing. Choosing None (Private) '
              'makes a shared item private: members immediately '
              'lose access, and anyone who adopted it no longer '
              'sees it in their schedule. Nothing is deleted — '
              'their schedules and the notes are kept, and sharing '
              'it with the same circle again restores their '
              'access. The app explains the impact and asks you '
              'to confirm before any sharing change saves.\n'
              'Once an item has been adopted, it can go private '
              'and return to its original circle, but it cannot '
              'move to a different circle. That protects the '
              'adopters and the members whose shared notes are on '
              'the item. Before anyone adopts, you can correct a '
              'wrong circle freely.',
            ),
            _divider(),
            _section(
              11,
              'Archiving puts an item away without deleting it. '
              'Archived items leave Daily Prayers and My Items '
              'and wait under Archived, where they can be '
              'unarchived. Archiving a shared item you have not '
              'adopted also removes it from your Circle Items '
              'list; unarchiving returns it there.\n'
              'Delete is permanent. An item you created can be '
              'deleted only when nobody has adopted it, so '
              'deleting can never pull a request out from under '
              'people praying for it.',
            ),
            _divider(),
            _section(
              12,
              'Settings, under Menu Items, tailors PrayAndShare '
              'to you. Message Text Size sets the size of note '
              'text. Recency Threshold sets how long an updated '
              'item keeps its bright green edge. App Theme Mode '
              'chooses Light, Dark, or System.\n'
              'Prayer Times sets the clock time for each part of '
              'day — Morning, Midday, Evening, and Night. Items '
              'scheduled by part of day follow these times, and '
              'suggested times from other members are translated '
              'through them. Profile, also under Menu Items, '
              'holds your display name, which is how other '
              'members see you.',
            ),
            _divider(),
            _section(
              13,
              'If something goes wrong, note what you were doing '
              'and the version shown on the About screen under '
              'Menu Items. That version identifies exactly which '
              'build you are running, which is the first thing '
              'support will ask for.',
            ),
            _divider(),
            const SizedBox(height: 24),
            SizedBox(height: MediaQuery.of(context).size.height),
          ],
        ),
      ),
    );
  }
}
