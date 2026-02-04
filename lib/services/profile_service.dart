import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static String get uid => _auth.currentUser!.uid;

  /// 🔹 SAVE / UPDATE PROFILE (FLAT STRUCTURE)
  static Future<void> saveProfile(Map<String, dynamic> profile) async {
    await _db.collection('users').doc(uid).set({
      ...profile, // ⬅️ FLATTENED (VERY IMPORTANT)
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// 🔹 LOAD PROFILE FROM CLOUD
  static Future<Map<String, dynamic>?> getProfile() async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return Map<String, dynamic>.from(doc.data()!);
  }

  /// 🔹 FIRST LOGIN INIT (RUN ON SIGNUP)
  /// customUid = your generated 10-digit ID
  static Future<void> initUserIfNeeded(String customUid) async {
    final ref = _db.collection('users').doc(uid);
    final doc = await ref.get();

    if (!doc.exists) {
      await ref.set({
        'customUid': customUid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
