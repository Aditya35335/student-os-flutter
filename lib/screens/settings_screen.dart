import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with TickerProviderStateMixin {
  bool _notificationsEnabled = true;

  // Animation Controllers
  late AnimationController _gearController;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _loadPrefs();

    _gearController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _gearController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
    });
  }

  Future<void> _toggleNotifications(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', value);
    setState(() => _notificationsEnabled = value);

    if (!value) {
      await NotificationService.cancelAll();
      if (mounted) _showSnack("🔇 Stealth Mode: ON (Silence)");
    } else {
      if (mounted) _showSnack("🔊 Active Mode: ON (Systems Armed)");
    }
  }

  Future<void> _clearHistory() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final batch = FirebaseFirestore.instance.batch();

    final snapshots = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tasks')
        .where('status', isEqualTo: 'Completed')
        .get();

    for (var doc in snapshots.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
    if (mounted) _showSnack("🗑️ Archives Incinerated.");
  }

  Future<void> _nukeData() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final tasks = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tasks')
        .get();
    for (var doc in tasks.docs) await doc.reference.delete();

    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'schedule': {},
    });
    await NotificationService.cancelAll();

    if (mounted) {
      _showSnack("☢️ CRITICAL: ZERO DAY RESET COMPLETE.");
      Navigator.pop(context);
    }
  }

  // --- FUN FUNCTIONS ---
  void _hackerMode() {
    Timer.periodic(const Duration(milliseconds: 200), (timer) {
      if (timer.tick > 5) {
        timer.cancel();
        _showSnack("💻 Access Granted. Welcome to the Mainframe.");
      }
    });
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Bypassing firewalls... 10%... 40%... 99%..."),
        duration: Duration(seconds: 1),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFF1E1E1E),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _confirmAction(
    String title,
    String body,
    VoidCallback onConfirm, {
    bool isDanger = false,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: isDanger ? Colors.redAccent : Colors.white10),
        ),
        title: Row(
          children: [
            Icon(
              isDanger ? Icons.warning_amber_rounded : Icons.info_outline,
              color: isDanger ? Colors.redAccent : Colors.blueAccent,
            ),
            const SizedBox(width: 10),
            Text(title, style: const TextStyle(color: Colors.white)),
          ],
        ),
        content: Text(body, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("ABORT"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isDanger ? Colors.redAccent : Colors.blueAccent,
            ),
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            child: Text(
              isDanger ? "NUKE IT" : "CONFIRM",
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        title: Row(
          children: [
            const Text(
              "Command Control",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 10),
            RotationTransition(
              turns: _gearController,
              child: const Icon(Icons.settings, color: Colors.white24),
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _sectionHeader("SYSTEM OVERRIDE", Colors.blueAccent),
          _CoolToggleCard(
            title: "Mission Alerts",
            subtitle: "Global notification override",
            icon: Icons.notifications_active,
            value: _notificationsEnabled,
            onChanged: _toggleNotifications,
          ),

          const SizedBox(height: 30),
          _sectionHeader("DATABASE OPS", Colors.orangeAccent),
          _AnimatedActionCard(
            title: "Purge Archives",
            subtitle: "Incinerate completed mission logs",
            icon: Icons.cleaning_services_outlined,
            color: Colors.orangeAccent,
            onTap: () => _confirmAction(
              "Purge History?",
              "This will verify you have no record of past completed assignments.",
              _clearHistory,
            ),
          ),

          const SizedBox(height: 30),
          _sectionHeader("EXPERIMENTAL", Colors.purpleAccent),
          _AnimatedActionCard(
            title: "Hacker Mode",
            subtitle: "Simulate mainframe access",
            icon: Icons.terminal,
            color: Colors.purpleAccent,
            onTap: _hackerMode,
          ),

          const SizedBox(height: 30),
          _sectionHeader("DANGER ZONE", Colors.redAccent),

          // PULSING RED BUTTON
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.redAccent.withOpacity(
                        0.2 * _pulseController.value,
                      ),
                      blurRadius: 10 + (10 * _pulseController.value),
                      spreadRadius: 2 * _pulseController.value,
                    ),
                  ],
                ),
                child: child,
              );
            },
            child: _AnimatedActionCard(
              title: "Factory Reset",
              subtitle: "WIPE ALL INTEL FOREVER",
              icon: Icons.delete_forever,
              color: Colors.redAccent,
              isDanger: true,
              onTap: () => _confirmAction(
                "NUCLEAR RESET ☢️",
                "This action cannot be undone. All your subjects, tasks, and schedules will be deleted forever.",
                _nukeData,
                isDanger: true,
              ),
            ),
          ),

          const SizedBox(height: 50),
          Center(
            child: Text(
              "ID: ${FirebaseAuth.instance.currentUser?.uid.substring(0, 8).toUpperCase() ?? 'UNKNOWN'}",
              style: const TextStyle(
                color: Colors.white10,
                letterSpacing: 2,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15, left: 5),
      child: Text(
        title,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          letterSpacing: 2,
          fontSize: 12,
        ),
      ),
    );
  }
}

// --- 1. COOL TOGGLE CARD (Power Switch) ---
class _CoolToggleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _CoolToggleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E24),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: value ? Colors.blueAccent.withOpacity(0.5) : Colors.white10,
        ),
        boxShadow: value
            ? [
                BoxShadow(
                  color: Colors.blueAccent.withOpacity(0.1),
                  blurRadius: 10,
                ),
              ]
            : [],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: value
                  ? Colors.blueAccent.withOpacity(0.2)
                  : Colors.white.withOpacity(0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: value ? Colors.blueAccent : Colors.white24,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: value ? Colors.white : Colors.white60,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: Colors.blueAccent,
            activeTrackColor: Colors.blueAccent.withOpacity(0.3),
            inactiveThumbColor: Colors.grey,
            inactiveTrackColor: Colors.white10,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

// --- 2. ANIMATED ACTION CARD (Bouncy Button) ---
class _AnimatedActionCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool isDanger;

  const _AnimatedActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.isDanger = false,
  });

  @override
  State<_AnimatedActionCard> createState() => _AnimatedActionCardState();
}

class _AnimatedActionCardState extends State<_AnimatedActionCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.95).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: widget.isDanger
                ? Colors.redAccent.withOpacity(0.1)
                : const Color(0xFF1E1E24),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.isDanger ? Colors.redAccent : Colors.white10,
            ),
          ),
          child: Row(
            children: [
              Icon(widget.icon, color: widget.color, size: 28),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        color: widget.isDanger
                            ? Colors.redAccent
                            : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.subtitle,
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: widget.color.withOpacity(0.5)),
            ],
          ),
        ),
      ),
    );
  }
}
