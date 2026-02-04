import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PresenceService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static String get uid => _auth.currentUser!.uid;

  /// ✅ SET ONLINE
  static Future<void> setOnline() async {
    await _db.collection('users').doc(uid).set({
      'online': true,
    }, SetOptions(merge: true));
  }

  /// ✅ SET OFFLINE
  static Future<void> setOffline() async {
    await _db.collection('users').doc(uid).set({
      'online': false,
    }, SetOptions(merge: true));
  }

  /// ✅ USER PRESENCE STREAM
  static Stream<DocumentSnapshot> userPresenceStream(String userUid) {
    return _db.collection('users').doc(userUid).snapshots();
  }
}
