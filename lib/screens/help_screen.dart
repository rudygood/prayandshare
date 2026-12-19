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
    'MODES - SIMPLE OR WITH TIMES',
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

  Widget _section(int index, String body, {Widget? excerpt}) {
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
          if (excerpt != null) ...[
            const SizedBox(height: 8),
            Padding(padding: prosePad, child: excerpt),
          ],
        ],
      ),
    );
  }

  Widget _divider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Divider(height: 2, thickness: 2, color: AppColors.brand),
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
              'PrayAndShare is an app for your mobile device that supports your daily private prayer life. If you choose, it can also share prayer items, notes, and updates with a circle of friends. But your personal prayer life is always kept private.\nOnly you will see:\n• your Daily Prayers schedule\n• private Prayer Items you create\n• which shared Prayer Items you adopt\n• notes and updates on your private Prayer Items\n• notes and updates on shared Prayer Items that you mark as private\nThe only things visible to other members of a Prayer Circle are:\n• the Prayer Items you share\n• the notes and updates you specify as shared',
            ),
            _divider(),
            _section(
              1,
              'PrayAndShare can be used in two scheduling modes: Simple or With Times. You choose the mode when you first launch the app, and you can change it later in Settings. Switching modes keeps your stored times, so nothing is lost if you switch back.\nSimple mode — you schedule Prayer Items for the days of the week you will pray for them.\nWith Times mode — you can also specify up to three times of day to pray, and schedule Prayer Items for those times on the chosen days.',
            ),
            _divider(),
            _section(
              2,
              'The main page has four tabs, shown as icons along the bottom.\nDaily Prayers is your prayer list for the day.\nPrayer Items is where you add and manage items or requests for prayer.\nPrayer Circles is where you create or join a prayer circle of other PrayAndShare subscribers.\nMenu Items provides access to Profile, Settings, Help, About, and Logout.\nThe name of the tab you are on appears at the top of the screen, under PrayAndShare.',
            excerpt: const _HeaderTabsMock(),
            ),
            _divider(),
            _section(
              3,
              'Daily Prayers lists the prayer items scheduled for the day. The scrollable date strip near the top lets you look at the schedule for other days. The colored portion of the box under the day number shows the portion of the day\'s prayer items that have been checked.\nYou indicate you have prayed for an item by tapping the circle beside it. Tap the item itself to view its notes and updates.\nWhen an entry has a bright green marker on its left edge, it has been recently added or updated; what counts as recent is a setting you define. Prayer Items shared with a Prayer Circle list the circle name. Private items say Private.\nIn With Times mode, your daily prayer items are grouped by the times of day you have scheduled. In Simple mode they are one checklist.',
            excerpt: const _DailyCardMock(),
            ),
            _divider(),
            _section(
              4,
              'Tap the + button in the top right corner of the Prayer Items (or Daily Prayers) screen to open New Prayer Item. Give the item a title and add details in the initial note if you wish.\nEnter the schedule information next. If you do not schedule an item, it will be labeled "Not scheduled" in your Prayer Items list and you can schedule it later. It will not appear in Daily Prayers until it is scheduled.\nFinally, specify whether this is a Private or shared Prayer Item using the Circle selector. Leave it at its default, "None (Private)", to keep the item private, or select a circle to share it.\nTap the check mark at the top of the screen to save.\nFor a quick capture, long-press the PrayAndShare icon on your home screen and tap Add Prayer Item: enter a title and an optional note, and the item is saved private and not scheduled. The Share Prayer Item shortcut beside it shares the item with a circle instead; the circle you last shared to is remembered. Add Event Prayer and Share Event Prayer work the same way, with the event date and time picked in the same sheet. While any items are not scheduled, Daily Prayers shows praying hands at the top with an amber count; tap it to open My Items and schedule them.',
            excerpt: const _AddFormMock(),
            ),
            _divider(),
            _section(
              5,
              'Event Prayer is the first scheduling option. It synchronizes a prayer with the date and time of a specific event, such as a surgery. If an Event Prayer is shared, its time is automatically adjusted for users in other time zones, and the time zone is shown. No other scheduling information should be added to an Event Prayer. Days before and Days after (up to 7 each) also put the item in Daily Prayers on the days around the event, at no set time, for praying before and after an occasion such as a surgery.\nSchedule Days chooses which days of the week the item appears in your schedule. Set All and Clear All are shortcuts for setting or clearing all days. In Simple mode a new item starts with every day set; clear the days you do not want, or Clear All to leave it not scheduled.\nUse the optional Date Range to limit the dates an item will appear in your schedule. Either date can be left blank and will be interpreted as "now" and "unending".\nIn With Times mode, Daily Prayer Times lets you specify up to three times a day for the Prayer Item to appear in your Daily Prayers schedule. You may choose times by part of day — Morning, Midday, Evening, Night — or a specific clock time. The parts of day use the times you set in Settings, so your list follows the rhythm you choose. Choosing the first schedule day fills in your Default Prayer Time from Settings.',
            excerpt: const _ScheduleMock(),
            ),
            _divider(),
            _section(
              6,
              'Prayer Items has three lists.\nMy Items lists all the items you have added or adopted. Items added without a schedule are labeled "Not scheduled".\nCircle Items lists what you or other Prayer Circle members have shared, grouped into Shared (not yet adopted by you) and Adopted (already in your schedule).\nArchived lists items you marked as archived because they are no longer active Prayer Items.\nActions are initiated in two ways. A primary action is performed by tapping on the text of an entry. Each item also has two secondary actions, reached by swiping the item left or tapping the "<" icon at the right of the entry.\nMy Items — the primary action is Edit the Item; the secondary actions are Notes & Updates and Archive.\nCircle Items — tapping a Shared item opens Adopt the Item; tapping an Adopted item opens its Notes & Updates. The secondary actions are Notes & Updates and Archive.\nArchived — there is no primary action. The secondary actions are Delete and Unarchive.\nThe magnifying glass searches titles, authors, and circles.',
            excerpt: const _ItemSwipeMock(),
            ),
            _divider(),
            _section(
              7,
              'Every Prayer Item carries its own Notes & Updates. Depending on the list, you reach them by tapping an entry or by swiping an entry and tapping the notes icon.\nThe notes are displayed in a list on their own screen. Each entry has a row of metadata showing Private or Shared, the author\'s name, and when it was added.\nAdd a new Note or Update with the + button at the top of the screen. A new note defaults to Private unless you choose Shared. Shared notes are visible to the Prayer Circle; Private notes are only visible to you. Notes on a private item are always private.\nYou may edit a note you added by tapping on its text. You may also delete a note you added: tap the "<" or swipe left on the note, then tap the trash can.',
            excerpt: const _NoteCardMock(),
            ),
            _divider(),
            _section(
              8,
              'A prayer circle is a group of PrayAndShare users who have been invited to share Prayer Items and their Notes & Updates. You may create a Prayer Circle and invite people to join, or join a Prayer Circle if invited. You may create up to three Prayer Circles, and you may join as many as you wish.\nTap the + button at the top of the Prayer Circles screen to create a new circle. Give your circle a unique name so it cannot be easily confused with other circles.\nIf you are invited to join a circle, you will receive a code that permits you to join. The people+ icon at the top of the Prayer Circles screen lets you enter your code and join. Users who install PrayAndShare to join a circle can enter their code during the first launch of the app. The Prayer Circles screen lists all the circles you have created and joined.\nTapping a Prayer Circle entry opens the Prayer Circle screen, which lists its members as Owner, Admin, or Member. The Owner (creator) can designate a Member as an Admin, remove Admin status, remove members, and delete the circle. Admins can invite people to become members and can remove members. Any member except the Owner can leave the circle; tapping your own name in the members list offers Leave Circle, or Delete Circle if you are the Owner. Only members can see what is shared with a circle.',
            excerpt: const Column(children: [_CirclesMock(), SizedBox(height: 8), _MembersMock()]),
            ),
            _divider(),
            _section(
              9,
              'If you are an Admin or the Owner, you will have an Invitations button on the Prayer Circle screen. Tapping it opens the Invitations screen, with two tabs: Invite and Pending. The invite process is described on the Invite tab, and invitations can be sent from there using the invitee\'s email. The Pending tab lists invitations that are still pending; an Admin or Owner can revoke an invitation or resend the invitation email. Any member can tap Member Suggestion at the bottom of the Prayer Circle screen to suggest someone by email; suggestions queue up with an amber count beside Invitations, and an Admin or Owner processes them from the Suggestions button on the Invite tab, which fills in the invite email; a suggestion stays queued until an invite is created for it or it is deleted.\nAn invitation is tied to a single email address. The person must sign in to PrayAndShare with that verified email, and the special code in the invitation lets that person — and only that person — join the circle. The code works once and expires in 10 days.',
            excerpt: const _InvitationsMock(),
            ),
            _divider(),
            _section(
              10,
              'Any member can create Shared Prayer Items, which appear in the Circle Items list. You may adopt a Shared Prayer Item into your Daily Prayers schedule, or archive it. When you adopt, you give it a schedule in the same manner as your private Prayer Items. The author\'s suggested time is shown as a suggestion, translated to your own prayer times; your schedule is always your own.\nNo one can see what you do with Shared Prayer Items. The only way other circle members will know you adopted an item is if you tell them, or if you share a Note or Update on it. Adoption does not copy the item: there is one item with one list of notes, so updates reach everyone praying for it.',
            ),
            _divider(),
            _section(
              11,
              'The Circle dropdown at the bottom of Add or Edit Prayer Item controls sharing. Switching a Prayer Item to None (Private) immediately removes it and its Notes & Updates from the view of members who adopted it, and it disappears from their Daily Prayers. Nothing is deleted — their schedules and the notes are kept, and sharing it with the same circle again restores their access. The app explains the impact and asks you to confirm before any sharing change is saved.\nOnce an item has been adopted, it can go private and return to its original circle, but it cannot move to a different circle. That protects the adopters and the members whose shared notes are on the item. You can correct a wrongly selected circle if you do it before anyone adopts the item.',
            ),
            _divider(),
            _section(
              12,
              'Archiving a Prayer Item removes it from the active lists and adds it to the Archived list. You would normally archive entries when you are done using them in your active prayer list. Archiving is safer than deleting because you can always unarchive an entry and return it to the active lists. Archiving a shared item you have not adopted also removes it from your Circle Items list; unarchiving returns it there. Archiving removes inactive items that become clutter without permanently deleting them.\nDelete is permanent, whether from the Archived list or from Edit Prayer Item. An item you created can be deleted only when nobody has adopted it, so deleting can never pull a request out from under people praying for it.',
            ),
            _divider(),
            _section(
              13,
              'Settings, under Menu Items, tailors PrayAndShare to you.\nScheduling Mode chooses Simple (by day) or With Times (by day & time). Your stored times are preserved if you switch to Simple and back.\nMessage Text Size sets the size of note text. Recency Threshold sets how long an updated item keeps its bright green edge. Display Mode chooses Light, Dark, or System. Intro shows the introduction when PrayAndShare opens.\nIn With Times mode, Prayer Times sets the clock time for each part of day — Morning, Midday, Evening, and Night. Items scheduled by part of day follow these times, and suggested times from other members are translated through them. Default Prayer Time is the time filled in when you first pick a schedule day for an item.\nProfile, also under Menu Items, holds your display name, which is how other members see you.',
            excerpt: const _SettingsMock(),
            ),
            _divider(),
            _section(
              14,
              'If something goes wrong, note what you were doing and the version shown on the About screen under Menu Items. That version identifies exactly which build you are running, which is the first thing support will ask for.',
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

// ---- Help screen excerpts (mocks) ----
// Drawn excerpts true to the real screens, light-locked on white so
// they read the same in both modes. Keep them in step with the
// layouts they picture.

class _MockFrame extends StatelessWidget {
  const _MockFrame({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(color: Colors.black87, fontSize: 13),
        child: child,
      ),
    );
  }
}

class _MockCard extends StatelessWidget {
  const _MockCard({required this.child, this.brace = AppColors.brand});
  final Widget child;
  final Color brace;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 6,
              decoration: BoxDecoration(
                color: brace,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                ),
              ),
            ),
            Expanded(child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
              child: child,
            )),
          ],
        ),
      ),
    );
  }
}

class _HeaderTabsMock extends StatelessWidget {
  const _HeaderTabsMock();
  @override
  Widget build(BuildContext context) {
    return _MockFrame(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.brand,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Image.asset('assets/icon/prayandshare_icon.png',
                    width: 34, height: 34),
                const SizedBox(width: 8),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PrayAndShare',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                    Text('Daily Prayers',
                        style: TextStyle(color: Colors.white, fontSize: 13)),
                  ],
                ),
                const Spacer(),
                const Icon(Icons.add_circle, color: Colors.white),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.brand,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Icon(Icons.checklist, color: Colors.white),
                Icon(Icons.volunteer_activism, color: Colors.white70),
                Icon(Icons.groups, color: Colors.white70),
                Icon(Icons.menu, color: Colors.white70),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyCardMock extends StatelessWidget {
  const _DailyCardMock();
  @override
  Widget build(BuildContext context) {
    return _MockFrame(
      child: _MockCard(
        brace: const Color(0xFF00C853),
        child: Row(
          children: [
            const Icon(Icons.radio_button_unchecked,
                color: AppColors.brand, size: 28),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mom — surgery recovery',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                  Text('Circle: Family', style: TextStyle(fontSize: 12)),
                  Text('Laura • 2h',
                      style: TextStyle(
                          fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MockField extends StatelessWidget {
  const _MockField({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade400),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(value),
        ),
      ],
    );
  }
}

class _AddFormMock extends StatelessWidget {
  const _AddFormMock();
  @override
  Widget build(BuildContext context) {
    return const _MockFrame(
      child: Column(
        children: [
          _MockField(label: 'Item Title', value: 'Mom — surgery recovery'),
          SizedBox(height: 10),
          _MockField(label: 'Initial Note / Update', value: 'Surgery Tuesday 9 AM'),
          SizedBox(height: 10),
          _MockField(label: 'Circle', value: 'None (Private)  ▾'),
        ],
      ),
    );
  }
}

class _ScheduleMock extends StatelessWidget {
  const _ScheduleMock();
  @override
  Widget build(BuildContext context) {
    const days = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    return _MockFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text('Schedule Days',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              Spacer(),
              Text('Set All  |  Clear All', style: TextStyle(fontSize: 13)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < days.length; i++) ...[
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == 0 || i == 6
                          ? Colors.grey.shade200
                          : AppColors.brand,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(days[i],
                        style: TextStyle(
                            color: i == 0 || i == 6
                                ? Colors.black54
                                : Colors.white,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
                if (i < days.length - 1) const SizedBox(width: 6),
              ],
            ],
          ),
          const SizedBox(height: 10),
          const _MockField(
              label: 'Daily Prayer Times', value: 'Morning  ▾     Evening  ▾'),
        ],
      ),
    );
  }
}

class _ItemSwipeMock extends StatelessWidget {
  const _ItemSwipeMock();
  @override
  Widget build(BuildContext context) {
    return _MockFrame(
      child: Row(
        children: [
          const Expanded(
            child: _MockCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mom — surgery recovery',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w600)),
                  Text('Daily (Morning, Evening)',
                      style: TextStyle(fontSize: 12)),
                  Text('Circle: Family', style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
          Container(
            width: 56,
            margin: const EdgeInsets.only(left: 6),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Column(
              children: [
                Icon(Icons.sticky_note_2_outlined, size: 24),
                SizedBox(height: 10),
                Icon(Icons.archive_outlined, size: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteCardMock extends StatelessWidget {
  const _NoteCardMock();
  @override
  Widget build(BuildContext context) {
    return _MockFrame(
      child: Row(
        children: [
          const Expanded(
            child: _MockCard(
              brace: Color(0xFF00C853),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Out of surgery, resting well. Thank you all!',
                      style: TextStyle(fontSize: 14)),
                  SizedBox(height: 4),
                  Text('Shared • Laura • 2h',
                      style: TextStyle(
                          fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          Container(
            width: 56,
            margin: const EdgeInsets.only(left: 6),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.delete, color: Colors.red, size: 24),
          ),
        ],
      ),
    );
  }
}

class _CirclesMock extends StatelessWidget {
  const _CirclesMock();
  @override
  Widget build(BuildContext context) {
    return const _MockFrame(
      child: _MockCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Family',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            Text('4 Members • Owner: Rudy', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _MembersMock extends StatelessWidget {
  const _MembersMock();
  @override
  Widget build(BuildContext context) {
    Widget member(String name, String role, {bool you = false}) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        decoration: BoxDecoration(
          color: you ? const Color(0xFFEBE0F3) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600)),
            Text(role, style: const TextStyle(fontSize: 12)),
          ],
        ),
      );
    }

    return _MockFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('MEMBERS (3)',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                  letterSpacing: 1)),
          const SizedBox(height: 6),
          member('Rudy (you — tap for Leave / Delete)', 'Owner', you: true),
          member('Laura', 'Admin'),
          member('Tim', 'Member'),
        ],
      ),
    );
  }
}

class _InvitationsMock extends StatelessWidget {
  const _InvitationsMock();
  @override
  Widget build(BuildContext context) {
    return _MockFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.brand,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('Invite',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('Pending'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const _MockField(
              label: 'INVITE MEMBERS BY EMAIL', value: 'friend@example.org'),
          const SizedBox(height: 8),
          const Align(
            alignment: Alignment.centerRight,
            child: Text('Create Invite Code',
                style: TextStyle(
                    color: AppColors.brand, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

class _SettingsMock extends StatelessWidget {
  const _SettingsMock();
  @override
  Widget build(BuildContext context) {
    return const _MockFrame(
      child: Column(
        children: [
          _MockField(
              label: 'Scheduling Mode', value: 'With Times (by day & time)  ▾'),
          SizedBox(height: 10),
          _MockField(label: 'Recency Threshold', value: '48 hours  ▾'),
          SizedBox(height: 10),
          _MockField(label: 'Default Prayer Time', value: 'Morning  ▾'),
        ],
      ),
    );
  }
}
