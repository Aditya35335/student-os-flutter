import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  final _controller = TextEditingController();
  final String uid = FirebaseAuth.instance.currentUser!.uid;

  // 🛑 ANTI-FLICKER FIX: Define Stream Here
  late Stream<QuerySnapshot> _subjectsStream;

  @override
  void initState() {
    super.initState();
    // 🛑 ANTI-FLICKER FIX: Initialize Stream ONCE
    _subjectsStream = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('subjects')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> _addSubject() async {
    if (_controller.text.isNotEmpty) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('subjects')
          .add({
            'name': _controller.text.trim(),
            'createdAt': FieldValue.serverTimestamp(),
          });
      _controller.clear();
      if (mounted) Navigator.pop(context);
    }
  }

  void _showAddDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text(
          "New Subject Protocol",
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: _controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: "Subject Name (e.g. Data Structures)",
            hintStyle: const TextStyle(color: Colors.white24),
            filled: true,
            fillColor: Colors.black26,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4CC9F0),
            ),
            onPressed: _addSubject,
            child: const Text(
              "INITIALIZE",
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

  Future<void> _deleteSubject(String id) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('subjects')
        .doc(id)
        .delete();
  }

  // 🔥 COOL ICON DETECTOR
  IconData _getIconForSubject(String name) {
    name = name.toLowerCase();
    if (name.contains('math') || name.contains('calc')) return Icons.calculate;
    if (name.contains('phys')) return Icons.flash_on;
    if (name.contains('chem') || name.contains('bio')) return Icons.science;
    if (name.contains('hist')) return Icons.history_edu;
    if (name.contains('geo')) return Icons.public;
    if (name.contains('code') || name.contains('soft') || name.contains('data'))
      return Icons.terminal;
    if (name.contains('eng')) return Icons.translate;
    if (name.contains('art') || name.contains('design')) return Icons.palette;
    return Icons.auto_stories; // Default
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        title: const Text("Arsenal (Subjects) 📚"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF4CC9F0),
        onPressed: _showAddDialog,
        child: const Icon(Icons.add, color: Colors.black),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _subjectsStream,
        builder: (context, snapshot) {
          // 🛑 FIX: Handle errors explicitly
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                "Data Access Error",
                style: TextStyle(color: Colors.red),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF4CC9F0)),
            );
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 60,
                    color: Colors.white10,
                  ),
                  SizedBox(height: 10),
                  Text(
                    "Arsenal Empty. Initialize Subjects.",
                    style: TextStyle(color: Colors.white38),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index];
              return Dismissible(
                key: Key(data.id),
                direction: DismissDirection.endToStart,
                onDismissed: (direction) => _deleteSubject(data.id),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF1E1E24),
                        Colors.white.withOpacity(0.05),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // 🔥 BIG LOGO CONTAINER
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF4CC9F0).withOpacity(0.15),
                          border: Border.all(
                            color: const Color(0xFF4CC9F0).withOpacity(0.3),
                          ),
                        ),
                        child: Icon(
                          _getIconForSubject(data['name']),
                          color: const Color(0xFF4CC9F0),
                          size: 32, // 🔥 LARGE ICON SIZE
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Text(
                          data['name'],
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18, // 🔥 LARGE TEXT SIZE
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios,
                        size: 16,
                        color: Colors.white38,
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
