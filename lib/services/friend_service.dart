import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FriendService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static String get myUid => _auth.currentUser!.uid;

  /// 🔹 GET AGENT INFO
  static Future<Map<String, dynamic>?> getAgentInfo(String appUserId) async {
    try {
      final query = await _db
          .collection('users')
          .where('appUserId', isEqualTo: appUserId)
          .limit(1)
          .get();
      if (query.docs.isEmpty) return null;
      return query.docs.first.data();
    } catch (e) {
      print("Search Error: $e");
      return null;
    }
  }

  /// 🔹 GET UID FROM APP ID
  static Future<String?> getFirebaseUidFromAppUid(String appUserId) async {
    final query = await _db
        .collection('users')
        .where('appUserId', isEqualTo: appUserId)
        .limit(1)
        .get();
    if (query.docs.isEmpty) return null;
    return query.docs.first.id;
  }

  /// 🔹 GET MY APP ID
  static Future<String?> getMyAppUserId() async {
    final doc = await _db.collection('users').doc(myUid).get();
    if (doc.exists && doc.data()!.containsKey('appUserId')) {
      return doc.data()!['appUserId'];
    }
    return null;
  }

  /// 🔹 SEND REQUEST
  static Future<void> sendFriendRequest(String targetAppUserId) async {
    final targetUid = await getFirebaseUidFromAppUid(targetAppUserId);
    if (targetUid == null) throw Exception("❌ Agent ID not found.");
    if (targetUid == myUid) throw Exception("🚫 Cannot recruit self.");

    final isFriendAlready = await isFriend(targetUid);
    if (isFriendAlready) throw Exception("⚠️ Already in squad.");

    // Check if already sent
    final sentCheck = await _db
        .collection('users')
        .doc(myUid)
        .collection('sent_requests')
        .doc(targetUid)
        .get();
    if (sentCheck.exists) throw Exception("⏳ Request already pending.");

    // Check if they already sent YOU a request (Auto-Accept scenario could be added here, but keeping simple)

    final now = FieldValue.serverTimestamp();
    final batch = _db.batch();

    // 1. Write to Target Inbox (Status: Pending)
    // 🔥 CRITICAL: Writes to the recipient's folder
    batch.set(
      _db
          .collection('users')
          .doc(targetUid)
          .collection('friend_requests')
          .doc(myUid),
      {'uid': myUid, 'sentAt': now, 'status': 'pending'},
    );

    // 2. Write to My Sent Box (Status: Pending)
    batch.set(
      _db
          .collection('users')
          .doc(myUid)
          .collection('sent_requests')
          .doc(targetUid),
      {'uid': targetUid, 'sentAt': now, 'status': 'pending'},
    );

    await batch.commit();
  }

  /// 🔹 ACCEPT REQUEST
  static Future<void> acceptFriendRequest(String senderUid) async {
    final now = FieldValue.serverTimestamp();
    final batch = _db.batch();

    // 1. Add to MY friends
    batch.set(
      _db.collection('users').doc(myUid).collection('friends').doc(senderUid),
      {'uid': senderUid, 'addedAt': now, 'status': 'accepted'},
    );

    // 2. Add ME to THEIR friends
    batch.set(
      _db.collection('users').doc(senderUid).collection('friends').doc(myUid),
      {'uid': myUid, 'addedAt': now, 'status': 'accepted'},
    );

    // 3. Delete request from MY inbox
    batch.delete(
      _db
          .collection('users')
          .doc(myUid)
          .collection('friend_requests')
          .doc(senderUid),
    );

    // 4. Delete request from THEIR sent box
    batch.delete(
      _db
          .collection('users')
          .doc(senderUid)
          .collection('sent_requests')
          .doc(myUid),
    );

    await batch.commit();
  }

  /// 🔹 REJECT REQUEST
  static Future<void> rejectFriendRequest(String senderUid) async {
    final batch = _db.batch();
    // Delete from MY inbox
    batch.delete(
      _db
          .collection('users')
          .doc(myUid)
          .collection('friend_requests')
          .doc(senderUid),
    );
    // Update THEIR sent box to 'rejected'
    batch.update(
      _db
          .collection('users')
          .doc(senderUid)
          .collection('sent_requests')
          .doc(myUid),
      {'status': 'rejected'},
    );
    await batch.commit();
  }

  /// 🔹 CANCEL REQUEST
  static Future<void> cancelSentRequest(String targetUid) async {
    final batch = _db.batch();
    batch.delete(
      _db
          .collection('users')
          .doc(myUid)
          .collection('sent_requests')
          .doc(targetUid),
    );
    batch.delete(
      _db
          .collection('users')
          .doc(targetUid)
          .collection('friend_requests')
          .doc(myUid),
    );
    await batch.commit();
  }

  /// 🔹 UNFRIEND
  static Future<void> unfriend(String friendUid) async {
    final batch = _db.batch();
    batch.delete(
      _db.collection('users').doc(myUid).collection('friends').doc(friendUid),
    );
    batch.delete(
      _db.collection('users').doc(friendUid).collection('friends').doc(myUid),
    );
    await batch.commit();
  }

  static Future<bool> isFriend(String otherUid) async {
    final doc = await _db
        .collection('users')
        .doc(myUid)
        .collection('friends')
        .doc(otherUid)
        .get();
    return doc.exists;
  }

  // 🔥 UPDATED STREAMS: Removed .orderBy() to prevent "Missing Index" bugs
  // We will sort them in the UI code instead.
  static Stream<QuerySnapshot> incomingRequestsStream() => _db
      .collection('users')
      .doc(myUid)
      .collection('friend_requests')
      .snapshots();

  static Stream<QuerySnapshot> sentRequestsStream() => _db
      .collection('users')
      .doc(myUid)
      .collection('sent_requests')
      .snapshots();

  static Stream<QuerySnapshot> friendsStream() =>
      _db.collection('users').doc(myUid).collection('friends').snapshots();
}
