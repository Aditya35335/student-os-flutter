import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import '../services/friend_service.dart';

class AgentBadgeScreen extends StatefulWidget {
  const AgentBadgeScreen({super.key});

  @override
  State<AgentBadgeScreen> createState() => _AgentBadgeScreenState();
}

class _AgentBadgeScreenState extends State<AgentBadgeScreen> {
  String? _myAppUserId;

  @override
  void initState() {
    super.initState();
    _loadMyId();
  }

  Future<void> _loadMyId() async {
    String? id = await FriendService.getMyAppUserId();
    if (mounted) setState(() => _myAppUserId = id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("DIGITAL BADGE", style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.bold, fontSize: 14)),
        centerTitle: true,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF4CC9F0).withOpacity(0.5), blurRadius: 30, spreadRadius: 5),
                ],
              ),
              child: _myAppUserId == null
                  ? const CircularProgressIndicator(color: Colors.black)
                  : QrImageView(
                      data: _myAppUserId!, // Embeds your Agent ID
                      version: QrVersions.auto,
                      size: 250.0,
                      backgroundColor: Colors.white,
                    ),
            ),
            const SizedBox(height: 40),
            const Text(
              "SCAN TO RECRUIT",
              style: TextStyle(color: Color(0xFF4CC9F0), fontWeight: FontWeight.bold, letterSpacing: 2),
            ),
            const SizedBox(height: 10),
            if (_myAppUserId != null)
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: _myAppUserId!));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("ID Copied to Clipboard")));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white24),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "ID: $_myAppUserId",
                    style: const TextStyle(color: Colors.white54, fontFamily: 'monospace', fontSize: 16),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}