import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_screen.dart';
import 'home_screen.dart';
import 'profile_setup_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _decideRoute();
  }

  Future<void> _decideRoute() async {
    await Future.delayed(const Duration(seconds: 2));

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _go(const LoginScreen());
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .get();

      if (doc.exists && doc.data()?['profileCompleted'] == true) {
        final data = doc.data()!;
        final prefs = await SharedPreferences.getInstance();

        await prefs.setString("uid", user.uid);
        await prefs.setString("appUserId", data["appUserId"] ?? "");
        await prefs.setString("fullName", data["fullName"] ?? "");
        await prefs.setString("phone", data["phone"] ?? "");
        await prefs.setString("college", data["college"] ?? "");
        await prefs.setString("branch", data["branch"] ?? "");

        // NEW: Sync Division
        await prefs.setString("division", data["division"] ?? "");

        await prefs.setString("roll", data["roll"] ?? "");
        await prefs.setString("year", data["year"] ?? "");
        await prefs.setString("semester", data["semester"] ?? "");
        await prefs.setString("email", data["email"] ?? "");
        await prefs.setString("avatar", data["avatar"] ?? "anime1");

        _go(HomeScreen());
      } else {
        _go(const ProfileSetupScreen());
      }
    } catch (e) {
      print("Error checking user: $e");
      _go(const LoginScreen());
    }
  }

  void _go(Widget page) {
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.black,
      body: Center(child: CircularProgressIndicator(color: Colors.white)),
    );
  }
}
