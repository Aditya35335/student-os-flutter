import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/id_generator.dart';

class UserService {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Future<bool> isProfileCompleted() async {
    final uid = _auth.currentUser!.uid;
    final doc = await _db.collection('users').doc(uid).get();

    if (!doc.exists) return false;
    return doc['profileCompleted'] == true;
  }

  Future<void> createUserIfNotExists({
    required String authProvider,
  }) async {
    final user = _auth.currentUser!;
    final uid = user.uid;

    final ref = _db.collection('users').doc(uid);
    final snap = await ref.get();

    if (!snap.exists) {
      await ref.set({
        'appUserId': IdGenerator.generate10DigitId(),
        'fullName': '',
        'email': user.email ?? '',
        'phone': '',
        'authProvider': authProvider,
        'profileCompleted': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> saveProfile({
    required String fullName,
    required String phone,
    String? email,
  }) async {
    final uid = _auth.currentUser!.uid;

    await _db.collection('users').doc(uid).update({
      'fullName': fullName,
      'phone': phone,
      'email': email ?? '',
      'profileCompleted': true,
    });
  }
}
