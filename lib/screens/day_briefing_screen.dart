import 'package:flutter/material.dart';
import '../services/class_schedule_service.dart';

class DayBriefingScreen extends StatefulWidget {
  final int dayIndex;
  const DayBriefingScreen({super.key, required this.dayIndex});

  @override
  State<DayBriefingScreen> createState() => _DayBriefingScreenState();
}

class _DayBriefingScreenState extends State<DayBriefingScreen> {
  List<ClassSession> _finalList = [];
  final Color _cyan = const Color(0xFF00E5FF);

  @override
  void initState() {
    super.initState();
    _prepareSchedule();
  }

  Future<void> _prepareSchedule() async {
    // 1. Get raw classes
    final rawClasses = await ClassScheduleService.getClassesForDay(
      widget.dayIndex,
    );

    // 2. Insert Breaks
    List<ClassSession> processed = [];
    for (int i = 0; i < rawClasses.length; i++) {
      processed.add(rawClasses[i]);

      // Check if there is a gap before the next class
      if (i < rawClasses.length - 1) {
        final currentEnd = rawClasses[i].endTime;
        final nextStart = rawClasses[i + 1].startTime;

        final endMin = currentEnd.hour * 60 + currentEnd.minute;
        final startMin = nextStart.hour * 60 + nextStart.minute;

        if (startMin > endMin) {
          // Found a gap! Add a Break card.
          processed.add(
            ClassSession(
              subject: "RECHARGE BREAK",
              room: "Cafeteria / Outside",
              type: "Break",
              startTime: currentEnd,
              endTime: nextStart,
              dayIndex: widget.dayIndex,
            ),
          );
        }
      }
    }
    setState(() => _finalList = processed);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: _cyan),
        title: Text(
          "DAILY BRIEFING",
          style: TextStyle(color: _cyan, fontFamily: 'Courier'),
        ),
      ),
      body: _finalList.isEmpty
          ? Center(
              child: Text(
                "NO MISSIONS TODAY",
                style: TextStyle(color: Colors.white54),
              ),
            )
          : PageView.builder(
              // Allows infinite looping
              itemBuilder: (context, index) {
                final session = _finalList[index % _finalList.length];
                return _buildCard(session, index % _finalList.length);
              },
            ),
    );
  }

  Widget _buildCard(ClassSession session, int index) {
    bool isBreak = session.type == "Break";
    return Center(
      child: Container(
        height: 400,
        width: 300,
        margin: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isBreak ? Colors.green : _cyan, width: 2),
          boxShadow: [
            BoxShadow(
              color: (isBreak ? Colors.green : _cyan).withOpacity(0.3),
              blurRadius: 20,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "MISSION #${index + 1}",
              style: const TextStyle(color: Colors.white54, letterSpacing: 2),
            ),
            const SizedBox(height: 30),
            Icon(
              isBreak ? Icons.coffee : Icons.school,
              size: 80,
              color: isBreak ? Colors.green : _cyan,
            ),
            const SizedBox(height: 30),
            Text(
              session.subject,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isBreak
                    ? Colors.green.withOpacity(0.2)
                    : _cyan.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                session.type.toUpperCase(),
                style: TextStyle(
                  color: isBreak ? Colors.green : _cyan,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 30),
            const Divider(color: Colors.grey),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.access_time, color: Colors.white70),
                const SizedBox(width: 10),
                Text(
                  "${session.startTime.format(context)} - ${session.endTime.format(context)}",
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                ),
              ],
            ),
            if (!isBreak) ...[
              const SizedBox(height: 10),
              Text(
                "📍 ${session.room}",
                style: const TextStyle(color: Colors.white54),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
