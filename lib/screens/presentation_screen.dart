import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../services/notification_service.dart';

class PresentationScreen extends StatefulWidget {
  const PresentationScreen({super.key});

  @override
  State<PresentationScreen> createState() => _PresentationScreenState();
}

class _PresentationScreenState extends State<PresentationScreen> {
  final _topicController = TextEditingController();
  String? _selectedSubject;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 7));
  bool _isLoading = false;
  final String uid = FirebaseAuth.instance.currentUser!.uid;

  Future<void> _savePresentation() async {
    if (_topicController.text.isEmpty || _selectedSubject == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("⚠️ Missing Intel. Fill all fields.")),
      );
      return;
    }

    setState(() => _isLoading = true);

    // Save to Cloud
    final docRef = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('presentations')
        .doc();
    await docRef.set({
      'subject': _selectedSubject,
      'topic': _topicController.text,
      'date': _selectedDate,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Schedule Cool Notification
    await NotificationService.schedulePresentation(
      docRef.id.hashCode,
      _topicController.text,
      _selectedSubject!,
      _selectedDate,
    );

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("🎤 Briefing Scheduled. Good luck.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        title: const Text("Presentation Tracker 🎤"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "NEW BRIEFING",
              style: TextStyle(
                color: Colors.purpleAccent,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 20),

            // Subject Dropdown (Loads from your subjects)
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('subjects')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const LinearProgressIndicator();
                final subjects = snapshot.data!.docs
                    .map((d) => d['name'].toString())
                    .toList();

                return DropdownButtonFormField<String>(
                  dropdownColor: const Color(0xFF1E1E24),
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDec("Select Subject"),
                  value: _selectedSubject,
                  items: subjects
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedSubject = val),
                );
              },
            ),
            const SizedBox(height: 15),

            TextField(
              controller: _topicController,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDec("Presentation Topic"),
            ),
            const SizedBox(height: 15),

            // Date Picker Card
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                "Presentation Date",
                style: TextStyle(color: Colors.white70),
              ),
              subtitle: Text(
                DateFormat('EEEE, d MMMM').format(_selectedDate),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              trailing: const Icon(
                Icons.calendar_today,
                color: Colors.purpleAccent,
              ),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2030),
                  builder: (context, child) => Theme(
                    data: ThemeData.dark().copyWith(
                      colorScheme: const ColorScheme.dark(
                        primary: Colors.purpleAccent,
                      ),
                    ),
                    child: child!,
                  ),
                );
                if (picked != null) setState(() => _selectedDate = picked);
              },
            ),

            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: _isLoading ? const SizedBox() : const Icon(Icons.save),
                label: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("LOCK IN DATE"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purpleAccent,
                  padding: const EdgeInsets.all(16),
                ),
                onPressed: _isLoading ? null : _savePresentation,
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDec(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white54),
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
