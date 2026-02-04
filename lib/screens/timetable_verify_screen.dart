import 'package:flutter/material.dart';
import '../models/timetable_entry.dart';
import '../models/break_entry.dart';

class TimetableVerifyScreen extends StatefulWidget {
  final List<TimetableEntry> timetable;
  final List<BreakEntry> breaks;
  final VoidCallback onConfirm;

  const TimetableVerifyScreen({
    super.key,
    required this.timetable,
    required this.breaks,
    required this.onConfirm,
  });

  @override
  State<TimetableVerifyScreen> createState() => _TimetableVerifyScreenState();
}

class _TimetableVerifyScreenState extends State<TimetableVerifyScreen> {
  late List<TimetableEntry> editableTimetable;

  @override
  void initState() {
    super.initState();
    editableTimetable = widget.timetable;
  }

  void _editEntry(TimetableEntry entry) async {
    final subjectController = TextEditingController(text: entry.subject);
    final roomController = TextEditingController(text: entry.room);

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Edit Class"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: subjectController,
              decoration: const InputDecoration(labelText: "Subject"),
            ),
            TextField(
              controller: roomController,
              decoration: const InputDecoration(labelText: "Room"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                entry.subject = subjectController.text;
                entry.room = roomController.text;
              });
              Navigator.pop(context);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Verify & Edit Timetable")),
      body: ListView.builder(
        itemCount: editableTimetable.length,
        itemBuilder: (context, index) {
          final entry = editableTimetable[index];
          return Card(
            child: ListTile(
              title: Text(entry.subject),
              subtitle: Text(
                "${entry.day} | ${entry.room}\n"
                "${_time(entry.startTime)} - ${_time(entry.endTime)}",
              ),
              trailing: IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => _editEntry(entry),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          widget.onConfirm();
          Navigator.pop(context);
        },
        label: const Text("Confirm Timetable"),
        icon: const Icon(Icons.check),
      ),
    );
  }

  String _time(DateTime t) {
    return "${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}";
  }
}
