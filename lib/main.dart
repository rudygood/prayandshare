import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'data/auth_repository.dart';
import 'firebase_options.dart';
import 'services/quick_action_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  QuickActionService.initialize();
  final repository = AuthRepository(
    FirebaseAuth.instance,
    FirebaseFirestore.instance,
  );
  runApp(PrayAndShareApp(authRepository: repository));
}
