import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../services/notification_service.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final String uid = FirebaseAuth.instance.currentUser!.uid;

  Map<String, dynamic> schedule = {};
  bool _isLoading = true;

  final List<String> days = const [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _fetchSchedule();
  }

  // 🔹 LOAD ESCAPE PLAN FROM CLOUD
  Future<void> _fetchSchedule() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (doc.exists &&
          doc.data() != null &&
          doc.data()!.containsKey('schedule')) {
        schedule = Map<String, dynamic>.from(doc.data()!['schedule']);
      } else {
        // Default structure if user has no schedule yet
        for (var day in days) {
          schedule[day] = {'enabled': false, 'start': '09:00', 'end': '17:00'};
        }
      }
    } catch (e) {
      debugPrint("Error fetching schedule: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 🔹 SAVE ESCAPE PLAN TO CLOUD
  Future<void> _saveSchedule() async {
    setState(() => _isLoading = true);

    try {
      // 1️⃣ Save to Firestore (CLOUD SOURCE OF TRUTH)
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'schedule': schedule,
        'scheduleUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 2️⃣ Notifications (safe)
      try {
        final dayMap = {
          'Monday': 1,
          'Tuesday': 2,
          'Wednesday': 3,
          'Thursday': 4,
          'Friday': 5,
          'Saturday': 6,
          'Sunday': 7,
        };

        for (var day in days) {
          if (schedule[day]?['enabled'] == true) {
            final endStr = schedule[day]['end'] ?? '17:00';
            final parts = endStr.split(':');

            await NotificationService.scheduleWeeklyDebrief(
              800 + dayMap[day]!,
              dayMap[day]!,
              int.parse(parts[0]),
              int.parse(parts[1]),
            );
          }
        }
      } catch (e) {
        debugPrint("Notification error: $e");
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Protocol Updated. 💾"),
            backgroundColor: Color(0xFF4CC9F0),
            duration: Duration(seconds: 1),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Save failed: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickTime(String day, String key) async {
    if (schedule[day]?['enabled'] != true) return;

    final parts = (schedule[day][key] ?? '09:00').split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      ),
      builder: (context, child) => Theme(data: ThemeData.dark(), child: child!),
    );

    if (picked != null) {
      setState(() {
        schedule[day][key] =
            "${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        title: const Text("The Escape Plan 🏃💨"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.save, color: Color(0xFF4CC9F0)),
            onPressed: _saveSchedule,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: days.length,
              itemBuilder: (_, i) {
                final day = days[i];
                schedule.putIfAbsent(
                  day,
                  () => {'enabled': false, 'start': '09:00', 'end': '17:00'},
                );

                final data = schedule[day];
                final bool isActive = data['enabled'] ?? false;

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.only(bottom: 15),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isActive
                        ? const Color(0xFF1E1E24)
                        : Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            day,
                            style: TextStyle(
                              color: isActive ? Colors.white : Colors.white38,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Switch(
                            value: isActive,
                            onChanged: (v) =>
                                setState(() => data['enabled'] = v),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (isActive)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _timeCard(
                              "START",
                              data['start'],
                              () => _pickTime(day, 'start'),
                            ),
                            const Icon(
                              Icons.arrow_forward,
                              color: Colors.white24,
                            ),
                            _timeCard(
                              "ESCAPE",
                              data['end'],
                              () => _pickTime(day, 'end'),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _timeCard(String label, String time, VoidCallback onTap) {
    final parts = time.split(':');
    final dt = DateTime(2022, 1, 1, int.parse(parts[0]), int.parse(parts[1]));

    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white38, fontSize: 10),
          ),
          const SizedBox(height: 6),
          Text(
            DateFormat.jm().format(dt),
            style: const TextStyle(
              color: Color(0xFF4CC9F0),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
