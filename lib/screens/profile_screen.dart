import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'profile_setup_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final String uid = FirebaseAuth.instance.currentUser!.uid;

  Map<String, dynamic> _userDoc = {};
  Map<String, dynamic> _profile = {};

  int _completed = 0;
  int _pending = 0;
  int _streak = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  // 🔹 LOAD PROFILE FROM CLOUD (FIXED – NO STRUCTURE CHANGE)
  Future<void> _loadProfile() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (doc.exists && doc.data() != null) {
        _userDoc = doc.data()!;

        // ✅ FIX: profile is FLAT in Firestore
        _profile = Map<String, dynamic>.from(_userDoc);

        _streak = _userDoc['streak'] ?? 0;
      }

      await _calculateStats();
    } catch (e) {
      debugPrint("Profile Load Error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 🔹 TASK STATS (UNCHANGED)
  Future<void> _calculateStats() async {
    try {
      final tasks = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('tasks')
          .get();

      int c = 0;
      int p = 0;

      for (var doc in tasks.docs) {
        if (doc.data()['status'] == 'Completed') {
          c++;
        } else {
          p++;
        }
      }

      if (mounted) {
        setState(() {
          _completed = c;
          _pending = p;
        });
      }
    } catch (e) {
      debugPrint("Stats Error: $e");
    }
  }

  // 🔹 COPY CUSTOM 10-DIGIT UID (UNCHANGED)
  void _copyShortId() {
    final String customUid = _userDoc['appUserId'] ?? "UNKNOWN";
    Clipboard.setData(ClipboardData(text: customUid));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Agent ID Copied 📋"),
        backgroundColor: Colors.greenAccent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0F2027),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // 🔹 SAFE PROFILE FIELDS (UNCHANGED)
    final String name = _profile['fullName'] ?? "Agent";
    final String avatar = _profile['avatar'] ?? "anime1";
    final String college = _profile['college'] ?? "N/A";
    final String branch = _profile['branch'] ?? "N/A";
    final String year = _profile['year'] ?? "N/A";
    final String sem = _profile['semester'] ?? "N/A";
    final String roll = _profile['roll'] ?? "N/A";
    final String division = _profile['division'] ?? "-";
    final String email = FirebaseAuth.instance.currentUser?.email ?? "N/A";
    final String phone = _profile['phone'] ?? "N/A";
    final String appUserId = _userDoc['appUserId'] ?? "---";

    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        title: const Text(
          "AGENT DOSSIER",
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Color(0xFF4CC9F0)),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ProfileSetupScreen(edit: true),
                ),
              );
              _loadProfile();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // --- ID CARD ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E1E24), Color(0xFF2C2C35)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.5),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 45,
                    backgroundColor: const Color(0xFF4CC9F0),
                    child: CircleAvatar(
                      radius: 42,
                      backgroundImage:
                          (avatar.contains('/') || avatar.contains('\\'))
                          ? FileImage(File(avatar))
                          : AssetImage("assets/avatars/$avatar.png")
                                as ImageProvider,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          "$year • $branch • $sem",
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: _copyShortId,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black26,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.vpn_key,
                                  color: Color(0xFFF72585),
                                  size: 14,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  "ID: $appUserId",
                                  style: const TextStyle(
                                    color: Color(0xFFF72585),
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                _statCard("STREAK", "$_streak", "DAYS", Colors.orange),
                const SizedBox(width: 15),
                _statCard("MISSIONS", "$_completed", "DONE", Colors.green),
              ],
            ),

            const SizedBox(height: 30),
            const Divider(color: Colors.white10),
            const SizedBox(height: 10),

            _infoRow(Icons.school, "College", college),
            _infoRow(Icons.computer, "Branch", branch),
            _infoRow(
              Icons.class_,
              "Class Info",
              "$year - $sem (Div $division)",
            ),
            _infoRow(Icons.confirmation_number, "Roll No", roll),
            _infoRow(Icons.phone, "Mobile", phone),
            _infoRow(Icons.email, "Email", email),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, String sub, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              sub,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white38,
                fontSize: 10,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white54, size: 20),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white24,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
