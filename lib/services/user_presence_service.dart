import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

class UserPresenceService {
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static String get uid => _auth.currentUser!.uid;

  static void init() {
    WidgetsBinding.instance.addObserver(_LifeCycleHandler());
    setOnline(true);
  }

  static Future<void> setOnline(bool online) async {
    await _db.collection('users').doc(uid).set({
      'online': online,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}

class _LifeCycleHandler extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      UserPresenceService.setOnline(true);
    } else {
      UserPresenceService.setOnline(false);
    }
  }
}
