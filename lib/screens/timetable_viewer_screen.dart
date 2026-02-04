import 'dart:io';
import 'package:flutter/material.dart';
import '../services/class_schedule_service.dart';

class TimetableViewerScreen extends StatefulWidget {
  const TimetableViewerScreen({super.key});

  @override
  State<TimetableViewerScreen> createState() => _TimetableViewerScreenState();
}

class _TimetableViewerScreenState extends State<TimetableViewerScreen> {
  File? _image;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    final path = await ClassScheduleService.getImagePath();
    if (path != null) {
      setState(() => _image = File(path));
    }
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Timetable?"),
        content: const Text(
          "This will delete the current timetable. This action cannot be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ClassScheduleService.clearAll();
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("FULL TIMETABLE"),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: _image == null
          ? const Center(
              child: Text(
                "No timetable uploaded",
                style: TextStyle(color: Colors.grey),
              ),
            )
          : InteractiveViewer(
              minScale: 0.5,
              maxScale: 4,
              child: Center(child: Image.file(_image!)),
            ),
    );
  }
}
