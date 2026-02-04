import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';
import 'dart:async';

class DailyLogScreen extends StatefulWidget {
  const DailyLogScreen({super.key});

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

class _DailyLogScreenState extends State<DailyLogScreen>
    with SingleTickerProviderStateMixin {
  final String uid = FirebaseAuth.instance.currentUser!.uid;
  bool _isLoading = false;
  Set<String> _selectedIds = {};
  Map<String, Map<String, dynamic>> _missionData = {};
  Map<String, dynamic> _schedule = {};

  late AnimationController _animController;
  late Stream<QuerySnapshot> _subjectsStream;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();

    _fetchSchedule();

    _subjectsStream = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('subjects')
        .snapshots();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _fetchSchedule() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      if (doc.exists && doc.data()!.containsKey('schedule')) {
        if (mounted) {
          setState(() {
            _schedule = Map<String, dynamic>.from(doc.data()!['schedule']);
          });
        }
      }
    } catch (e) {
      print("Schedule fetch error: $e");
    }
  }

  Future<void> _updateStreakBackground() async {
    try {
      final userRef = FirebaseFirestore.instance.collection('users').doc(uid);
      final userDoc = await userRef.get(
        const GetOptions(source: Source.serverAndCache),
      );
      final today = DateTime.now();
      final todayStr = "${today.year}-${today.month}-${today.day}";
      int currentStreak = 0;
      String lastLogDate = "";
      if (userDoc.exists) {
        currentStreak = userDoc.data()?['streak'] ?? 0;
        lastLogDate = userDoc.data()?['lastLogDate'] ?? "";
      }
      if (lastLogDate == todayStr) return;
      final yesterday = today.subtract(const Duration(days: 1));
      final yesterdayStr =
          "${yesterday.year}-${yesterday.month}-${yesterday.day}";
      if (lastLogDate == yesterdayStr) {
        currentStreak++;
      } else {
        currentStreak = 1;
      }
      await userRef.set({
        'streak': currentStreak,
        'lastLogDate': todayStr,
      }, SetOptions(merge: true));
    } catch (e) {
      print("Streak error: $e");
    }
  }

  Future<void> _submitLog() async {
    if (_selectedIds.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("⚠️ No missions selected.")));
      return;
    }

    setState(() => _isLoading = true);
    final batch = FirebaseFirestore.instance.batch();

    try {
      for (var id in _selectedIds) {
        final data = _missionData[id]!;
        final docRef = FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('tasks')
            .doc();

        DateTime finalDue = data['dueDate'];
        final dayName = DateFormat('EEEE').format(finalDue);

        if (_schedule.containsKey(dayName) && _schedule[dayName] != null) {
          final startStr = _schedule[dayName]['start'] ?? '09:00';
          final parts = startStr.split(':');
          finalDue = DateTime(
            finalDue.year,
            finalDue.month,
            finalDue.day,
            int.parse(parts[0]),
            int.parse(parts[1]),
          );
        } else {
          finalDue = DateTime(
            finalDue.year,
            finalDue.month,
            finalDue.day,
            9,
            0,
          );
        }

        batch.set(docRef, {
          'subjectId': id,
          'subjectName': data['name'],
          'type': data['type'],
          'description': data['desc'],
          'dueDate': finalDue,
          'status': 'Pending',
          'isWritten': false,
          'createdAt': FieldValue.serverTimestamp(),
          'printsNeeded': data['printsNeeded'] ?? false,
          'printType': data['printType'] ?? 'BW',
          'printsDone': false,
        });

        final uniqueId = docRef.id.hashCode;
        NotificationService.scheduleSubmissionReminders(
          uniqueId,
          data['name'],
          data['type'],
          finalDue,
        );

        if (data['printsNeeded'] == true) {
          NotificationService.schedulePrintReminder(
            uniqueId + 1,
            data['name'],
            finalDue,
          );
        }
      }

      final prefs = await SharedPreferences.getInstance();
      final todayStr = DateTime.now().toIso8601String().split('T')[0];
      await prefs.setBool('debrief_shown_$todayStr', true);

      await batch.commit().timeout(const Duration(seconds: 5));
      _updateStreakBackground();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Directives Received. Streak Updated. 🔥"),
            backgroundColor: Color(0xFF4CC9F0),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Saved Offline. Syncing soon..."),
            backgroundColor: Colors.orangeAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<DateTime> _pickDate(BuildContext context, DateTime current) async {
    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);
    final tomorrow = todayMidnight.add(const Duration(days: 1));
    DateTime? picked = await showDialog<DateTime>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("Deadline?", style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dateOption(context, "Today", todayMidnight, Colors.greenAccent),
            _dateOption(context, "Tomorrow ⚡", tomorrow, Colors.orangeAccent),
            _dateOption(
              context,
              "Day After 🗓️",
              todayMidnight.add(const Duration(days: 2)),
              Colors.blueAccent,
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month, color: Colors.white),
              title: const Text(
                "Custom",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () => Navigator.pop(context, DateTime(0)),
            ),
          ],
        ),
      ),
    );
    if (picked == null) return current;
    if (picked.year == 0) {
      if (!mounted) return current;
      final customDate = await showDatePicker(
        context: context,
        initialDate: current.isBefore(todayMidnight) ? todayMidnight : current,
        firstDate: todayMidnight,
        lastDate: DateTime(now.year + 1),
        builder: (context, child) => Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF4CC9F0),
              onPrimary: Colors.black,
              surface: Color(0xFF1E1E24),
            ),
          ),
          child: child!,
        ),
      );
      return customDate ?? current;
    }
    return picked;
  }

  Widget _dateOption(
    BuildContext context,
    String label,
    DateTime date,
    Color color,
  ) {
    return ListTile(
      leading: Icon(Icons.flash_on, color: color),
      title: Text(label, style: const TextStyle(color: Colors.white)),
      subtitle: Text(
        DateFormat('EEE, MMM d').format(date),
        style: TextStyle(color: color),
      ),
      onTap: () => Navigator.pop(context, date),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        title: const Text("Mission Board 📝"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      // 🔥 FIX 1: CustomScrollView allows the whole page to scroll when keyboard opens
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                "SELECT ACTIVE SUBJECTS",
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),

          // 🔥 GRID OF SUBJECTS
          StreamBuilder<QuerySnapshot>(
            stream: _subjectsStream,
            builder: (context, snapshot) {
              if (!snapshot.hasData)
                return const SliverToBoxAdapter(
                  child: Center(child: CircularProgressIndicator()),
                );
              final docs = snapshot.data!.docs;

              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.1,
                  ),
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final doc = docs[index];
                    final isSelected = _selectedIds.contains(doc.id);
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedIds.remove(doc.id);
                            _missionData.remove(doc.id);
                          } else {
                            _selectedIds.add(doc.id);
                            _missionData[doc.id] = {
                              'name': doc['name'],
                              'type': 'Assignment',
                              'desc': '',
                              'dueDate': DateTime.now().add(
                                const Duration(days: 1),
                              ),
                              'printsNeeded': false,
                              'printType': 'BW',
                            };
                          }
                        });
                      },
                      child: SlideTransition(
                        position:
                            Tween<Offset>(
                              begin: const Offset(0, 0.5),
                              end: Offset.zero,
                            ).animate(
                              CurvedAnimation(
                                parent: _animController,
                                curve: Interval(
                                  index * 0.1,
                                  1.0,
                                  curve: Curves.easeOut,
                                ),
                              ),
                            ),
                        child: FadeTransition(
                          opacity: Tween<double>(begin: 0, end: 1).animate(
                            CurvedAnimation(
                              parent: _animController,
                              curve: Interval(
                                index * 0.1,
                                1.0,
                                curve: Curves.easeIn,
                              ),
                            ),
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF1E1E24)
                                  : Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF4CC9F0)
                                    : Colors.transparent,
                                width: 2,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: const Color(
                                          0xFF4CC9F0,
                                        ).withOpacity(0.3),
                                        blurRadius: 12,
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  doc['name'],
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                if (isSelected) ...[
                                  const SizedBox(height: 8),
                                  const Icon(
                                    Icons.check_circle,
                                    color: Color(0xFF4CC9F0),
                                    size: 20,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }, childCount: docs.length),
                ),
              );
            },
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 20)),

          // 🔥 BOTTOM PANEL (Now scrollable part of the page)
          if (_selectedIds.isNotEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E24),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(25),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "INTEL DETAILS",
                      style: TextStyle(
                        color: Colors.white54,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // List of selected items forms
                    Column(
                      children: _selectedIds.map((id) {
                        final data = _missionData[id]!;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 15),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data['name'],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: () => setState(() {
                                      data['type'] =
                                          data['type'] == 'Assignment'
                                          ? 'Practical'
                                          : 'Assignment';
                                      if (data['type'] == 'Assignment')
                                        data['printsNeeded'] = false;
                                    }),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: data['type'] == 'Assignment'
                                            ? Colors.blueAccent
                                            : Colors.orangeAccent,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Text(
                                        data['type'],
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 15),
                                  GestureDetector(
                                    onTap: () async {
                                      final d = await _pickDate(
                                        context,
                                        data['dueDate'],
                                      );
                                      setState(() => data['dueDate'] = d);
                                    },
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.calendar_today,
                                          size: 16,
                                          color: Colors.white54,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          DateFormat(
                                            'MMM d',
                                          ).format(data['dueDate']),
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                onChanged: (v) => data['desc'] = v,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                                decoration: const InputDecoration(
                                  hintText: "Enter description (e.g. Q1-5)",
                                  hintStyle: TextStyle(color: Colors.white24),
                                  border: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Colors.white12,
                                    ),
                                  ),
                                  isDense: true,
                                ),
                              ),

                              // 🔥 PRINTS SECTION
                              if (data['type'] == 'Practical') ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    SizedBox(
                                      height: 24,
                                      width: 24,
                                      child: Checkbox(
                                        value: data['printsNeeded'],
                                        activeColor: Colors.blueAccent,
                                        side: const BorderSide(
                                          color: Colors.white54,
                                        ),
                                        onChanged: (val) => setState(
                                          () => data['printsNeeded'] = val!,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      "Prints Needed?",
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                                if (data['printsNeeded'] == true)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: 8,
                                      left: 32,
                                    ),
                                    child: Row(
                                      children: [
                                        _printOptionChip(data, 'BW', 'B&W'),
                                        const SizedBox(width: 10),
                                        _printOptionChip(
                                          data,
                                          'Color',
                                          'Color',
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submitLog,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4CC9F0),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.black,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                "CONFIRM & UPDATE STREAK",
                                style: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 30), // Padding for scrolling
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _printOptionChip(
    Map<String, dynamic> data,
    String type,
    String label,
  ) {
    bool isSelected = data['printType'] == type;
    return GestureDetector(
      onTap: () => setState(() => data['printType'] = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? Colors.white : Colors.white30),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white54,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
