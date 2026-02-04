import 'package:flutter/material.dart';
import '../models/timetable_entry.dart';
import '../models/break_entry.dart';
import '../services/timetable_logic_service.dart';

class DashboardScreen extends StatefulWidget {
  final List<TimetableEntry> timetable;
  final List<BreakEntry> breaks;

  const DashboardScreen({
    super.key,
    required this.timetable,
    required this.breaks,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final Set<String> _dismissed = {};

  @override
  Widget build(BuildContext context) {
    final nextClass = TimetableLogicService.getNextClass(
      widget.timetable,
      widget.breaks,
    );

    final currentBreak = TimetableLogicService.getCurrentBreak(widget.breaks);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("DASHBOARD"),
        backgroundColor: Colors.transparent,
      ),
      body: Column(
        children: [
          _buildNextSection(nextClass, currentBreak),
          const SizedBox(height: 16),
          Expanded(child: _buildDeck()),
        ],
      ),
    );
  }

  /// 🔥 NEXT CLASS / BREAK WIDGET
  Widget _buildNextSection(TimetableEntry? next, BreakEntry? currentBreak) {
    if (currentBreak != null) {
      return _card(
        title: "BREAK TIME",
        subtitle: currentBreak.label,
        time: "${_fmt(currentBreak.startTime)} - ${_fmt(currentBreak.endTime)}",
        color: Colors.orange,
      );
    }

    if (next == null) {
      return _card(
        title: "ALL MISSIONS COMPLETE",
        subtitle: "No more classes today",
        time: "",
        color: Colors.green,
      );
    }

    return _card(
      title: "NEXT CLASS",
      subtitle: next.subject,
      time: "${_fmt(next.startTime)} - ${_fmt(next.endTime)} | ${next.room}",
      color: Colors.cyan,
    );
  }

  /// 🃏 DECK OF CARDS
  Widget _buildDeck() {
    final today = DateTime.now().weekday;
    final todayName = _weekday(today);

    final cards = widget.timetable
        .where((e) => e.day.toLowerCase() == todayName.toLowerCase())
        .where((e) => !_dismissed.contains(e.id))
        .toList();

    cards.sort((a, b) => a.startTime.compareTo(b.startTime));

    if (cards.isEmpty) {
      return const Center(
        child: Text("NO CLASSES LEFT", style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.builder(
      itemCount: cards.length,
      itemBuilder: (context, index) {
        final entry = cards[index];
        return Dismissible(
          key: ValueKey(entry.id),
          direction: DismissDirection.endToStart,
          onDismissed: (_) {
            setState(() => _dismissed.add(entry.id));
          },
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            color: Colors.green,
            child: const Icon(Icons.check, color: Colors.white),
          ),
          child: _card(
            title: entry.subject,
            subtitle: entry.room,
            time: "${_fmt(entry.startTime)} - ${_fmt(entry.endTime)}",
            color: Colors.blueGrey,
          ),
        );
      },
    );
  }

  Widget _card({
    required String title,
    required String subtitle,
    required String time,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(subtitle, style: const TextStyle(color: Colors.white)),
          if (time.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                time,
                style: TextStyle(color: color.withOpacity(0.8)),
              ),
            ),
        ],
      ),
    );
  }

  String _fmt(DateTime t) =>
      "${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}";

  String _weekday(int w) {
    const map = {
      1: "monday",
      2: "tuesday",
      3: "wednesday",
      4: "thursday",
      5: "friday",
      6: "saturday",
      7: "sunday",
    };
    return map[w]!;
  }
}
