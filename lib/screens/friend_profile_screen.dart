import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/friend_service.dart';

class FriendProfileScreen extends StatelessWidget {
  final String friendUid;
  const FriendProfileScreen({super.key, required this.friendUid});

  void _confirmUnfriend(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.redAccent.withOpacity(0.5)),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.redAccent),
            SizedBox(width: 10),
            Text("TERMINATE LINK?", style: TextStyle(color: Colors.white)),
          ],
        ),
        content: const Text(
          "This action will remove this agent from your squad.\n\nAre you sure?",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CANCEL", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              await FriendService.unfriend(friendUid);
              if (context.mounted) {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Close profile
              }
            },
            child: const Text(
              "TERMINATE",
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(friendUid)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData)
          return const Scaffold(
            backgroundColor: Color(0xFF0F2027),
            body: Center(
              child: CircularProgressIndicator(color: Colors.greenAccent),
            ),
          );
        final d = snap.data!;
        if (!d.exists)
          return const Scaffold(
            backgroundColor: Color(0xFF0F2027),
            body: Center(
              child: Text(
                "Agent not found",
                style: TextStyle(color: Colors.white),
              ),
            ),
          );

        final data = d.data() as Map<String, dynamic>;
        String displayName = "Unknown Agent";
        String rawName = data['fullName'] ?? data['name'] ?? "";
        if (rawName.isEmpty || rawName.contains('@')) {
          displayName = "Agent ${data['appUserId'] ?? 'Unknown'}";
        } else {
          displayName = rawName;
        }

        // 🔥 FIXED IMAGE LOGIC
        ImageProvider? bgImage;
        if (data['photoURL'] != null) {
          bgImage = NetworkImage(data['photoURL']);
        } else {
          String av = data['avatar'] ?? "anime1";
          bgImage = AssetImage("assets/avatars/$av.png");
        }

        return Scaffold(
          backgroundColor: const Color(0xFF0F2027),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.greenAccent),
            title: const Text(
              "AGENT DATA",
              style: TextStyle(
                fontSize: 14,
                letterSpacing: 2,
                color: Colors.white54,
              ),
            ),
            centerTitle: true,
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.greenAccent,
                    backgroundImage: bgImage, // 🔥 Fixed
                    child: bgImage == null
                        ? const Icon(
                            Icons.person,
                            size: 60,
                            color: Colors.black,
                          )
                        : null,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    displayName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.greenAccent.withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      "ID: ${data['appUserId'] ?? 'N/A'}",
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontFamily: 'monospace',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 50),
                  SizedBox(
                    width: 200,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent.withOpacity(0.2),
                        foregroundColor: Colors.redAccent,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        side: const BorderSide(color: Colors.redAccent),
                      ),
                      icon: const Icon(Icons.person_remove),
                      label: const Text(
                        "UNFRIEND AGENT",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () =>
                          _confirmUnfriend(context), // 🔥 Added Confirmation
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
