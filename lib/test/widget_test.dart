import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prayandshare/screens/auth_screen.dart';

void main() {
  testWidgets('auth screen shows sign in', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          onSignIn: (email, password) async {},
          onRegister: (name, email, password) async {},
          onResetPassword: (email) async {},
        ),
      ),
    );

    expect(find.text('PrayAndShare'), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);
  });
}
