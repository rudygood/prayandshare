import 'package:flutter/material.dart';

import '../widgets/app_header_title.dart';
import '../version.dart';
import 'about_screen.dart';
import 'help_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

class MoreMenuScreen extends StatelessWidget {
  const MoreMenuScreen({
    super.key,
    required this.uid,
    required this.email,
    required this.displayName,
    required this.onSignOut,
    required this.onDeleteAccount,
  });

  final String uid;
  final String email;
  final String displayName;
  final Future<void> Function() onSignOut;
  final Future<void> Function(String password) onDeleteAccount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        leading: Padding(
          padding: const EdgeInsets.all(2),
          child: Image.asset('assets/icon/prayandshare_icon.png'),
        ),
        title: const AppHeaderTitle(tabLabel: 'Menu Items'),
        backgroundColor: theme.colorScheme.tertiary,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProfileScreen(uid: uid, email: email, displayName: displayName),
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => SettingsScreen(uid: uid)));
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.help_outline),
            title: const Text('Help', style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const HelpScreen()));
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About', style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const AboutScreen()));
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout', style: TextStyle(color: Colors.red)),
            onTap: onSignOut,
          ),
          const SizedBox(height: 40),
          Center(
            child: Text('Version $versionStamp', style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
