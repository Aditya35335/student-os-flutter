import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class TimetableCloudService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseStorage _storage = FirebaseStorage.instance;

  static String get uid => _auth.currentUser!.uid;

  /// 🔹 Upload timetable image to cloud
  static Future<String> uploadTimetable(File image) async {
    final ref = _storage.ref('timetables/$uid/timetable.jpg');

    final uploadTask = await ref.putFile(image);
    final downloadUrl = await uploadTask.ref.getDownloadURL();

    await _db.collection('users').doc(uid).set({
      'timetableImageUrl': downloadUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return downloadUrl;
  }

  /// 🔹 Get timetable image URL (SAFE)
  static Future<String?> getTimetableUrl() async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return doc.data()?['timetableImageUrl'];
  }

  /// 🔹 Delete timetable completely
  static Future<void> deleteTimetable() async {
    try {
      await _storage.ref('timetables/$uid/timetable.jpg').delete();
    } catch (_) {
      // ignore if not exists
    }

    await _db.collection('users').doc(uid).update({
      'timetableImageUrl': FieldValue.delete(),
    });
  }
}
