import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'data/auth_repository.dart';
import 'data/repositories.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/verify_email_screen.dart';
import 'theme/app_theme.dart';

class PrayAndShareApp extends StatelessWidget {
  const PrayAndShareApp({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: authRepository.userChanges,
      builder: (context, userSnapshot) {
        final user = userSnapshot.data;
        if (user == null) {
          return _materialApp(ThemeMode.system, const AuthGateBody());
        }
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: ProfileRepository(FirebaseFirestore.instance).watchProfile(user.uid),
          builder: (context, profileSnapshot) {
            final modeName = profileSnapshot.data?.data()?['themeMode'] as String?;
            final mode = ThemeMode.values.firstWhere(
              (value) => value.name == modeName,
              orElse: () => ThemeMode.system,
            );
            return _materialApp(mode, const AuthGateBody());
          },
        );
      },
    );
  }

  MaterialApp _materialApp(ThemeMode mode, Widget home) {
    return MaterialApp(
      title: 'PrayAndShare',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: mode,
      home: home,
    );
  }
}

class AuthGateBody extends StatelessWidget {
  const AuthGateBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const AuthGate();
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authRepository = AuthRepository(
      FirebaseAuth.instance,
      FirebaseFirestore.instance,
    );
    return StreamBuilder<User?>(
      stream: authRepository.userChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final user = snapshot.data;
        if (user == null) {
          return AuthScreen(
            onSignIn: authRepository.signIn,
            onRegister: authRepository.register,
            onResetPassword: authRepository.sendPasswordReset,
          );
        }
        if (!user.emailVerified) {
          return VerifyEmailScreen(
            email: user.email ?? '',
            onResend: authRepository.resendVerification,
            onCheckVerified: authRepository.reloadAndCheckVerified,
            onSignOut: authRepository.signOut,
          );
        }
        return HomeScreen(
          uid: user.uid,
          email: user.email ?? '',
          displayName: user.displayName ?? '',
          onSignOut: authRepository.signOut,
          onDeleteAccount: authRepository.deleteAccount,
        );
      },
    );
  }
}
