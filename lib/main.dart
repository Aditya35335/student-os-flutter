import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'services/notification_service.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_setup_screen.dart';

Future<void> main() async {
  // ✅ REQUIRED: bindings
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Firebase (unchanged)
  await Firebase.initializeApp();

  // ✅ Notifications (correct place)
  await NotificationService.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'StudyFlow',

      // ❌ LOOK & FEEL UNCHANGED
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F2027),
        colorScheme: const ColorScheme.dark(primary: Color(0xFF4CC9F0)),
      ),

      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasData) {
          final uid = snapshot.data!.uid;

          return StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .snapshots(),
            builder: (context, userSnap) {
              if (!userSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              if (userSnap.data!.exists) {
                final data = userSnap.data!.data() as Map<String, dynamic>;

                // 🔒 Mandatory profile check (unchanged)
                if (data.containsKey('profileCompleted') &&
                    data['profileCompleted'] == true) {
                  return const HomeScreen();
                }
              }

              // 🚫 Force profile setup
              return const ProfileSetupScreen(edit: false);
            },
          );
        }

        return const LoginScreen();
      },
    );
  }
}
