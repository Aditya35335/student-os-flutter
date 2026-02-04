import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EscapePlanService {
  static final _firestore = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static String get _uid => _auth.currentUser!.uid;

  // 🔹 Save full weekly escape plan
  static Future<void> saveEscapePlan(
    Map<String, dynamic> schedule,
  ) async {
    await _firestore.collection('users').doc(_uid).set({
      'schedule': schedule,
      'scheduleUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // 🔹 Load escape plan
  static Future<Map<String, dynamic>> loadEscapePlan() async {
    final doc =
        await _firestore.collection('users').doc(_uid).get();

    if (!doc.exists) return {};

    final data = doc.data();
    if (data == null || !data.containsKey('schedule')) {
      return {};
    }

    return Map<String, dynamic>.from(data['schedule']);
  }
}
