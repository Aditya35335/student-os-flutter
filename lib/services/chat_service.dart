import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static String get myUid => _auth.currentUser!.uid;

  static String getChatId(String friendUid) {
    List<String> ids = [myUid, friendUid];
    ids.sort();
    return ids.join("_");
  }

  /// 🔹 SEND MESSAGE
  static Future<void> sendMessage(String friendUid, String text) async {
    final chatId = getChatId(friendUid);
    final timestamp = FieldValue.serverTimestamp();

    // 1. Add Message
    await _db.collection('chats').doc(chatId).collection('messages').add({
      'sender': myUid,
      'text': text,
      'timestamp': timestamp,
      'status': 'sent',
      'deletedBy': [],
    });

    // 2. Update Chat Metadata
    await _db.collection('chats').doc(chatId).set({
      'lastMessage': text,
      'lastTime': timestamp,
      'users': [myUid, friendUid],
      'typing_$myUid': false,
      'unread_$friendUid': FieldValue.increment(1),
    }, SetOptions(merge: true));
  }

  /// 🔹 1. GET CHAT METADATA (For Wipe Info)
  static Stream<DocumentSnapshot> chatMetadataStream(String friendUid) {
    final chatId = getChatId(friendUid);
    return _db.collection('chats').doc(chatId).snapshots();
  }

  /// 🔹 2. GET RAW MESSAGES
  static Stream<QuerySnapshot> messagesStream(String friendUid) {
    final chatId = getChatId(friendUid);
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  /// 🔹 MARK SEEN
  static Future<void> markMessagesSeen(String friendUid) async {
    final chatId = getChatId(friendUid);
    await _db.collection('chats').doc(chatId).update({'unread_$myUid': 0});

    final query = await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .where('sender', isNotEqualTo: myUid)
        .where('status', isEqualTo: 'sent')
        .get();

    final batch = _db.batch();
    for (var doc in query.docs) {
      batch.update(doc.reference, {'status': 'seen'});
    }
    if (query.docs.isNotEmpty) await batch.commit();
  }

  // 🔥 RESTORED: SET TYPING STATUS
  static Future<void> setTyping(String friendUid, bool isTyping) async {
    final chatId = getChatId(friendUid);
    await _db.collection('chats').doc(chatId).set({
      'typing_$myUid': isTyping,
    }, SetOptions(merge: true));
  }

  // 🔥 RESTORED: GET TYPING STREAM (The missing function!)
  static Stream<DocumentSnapshot> typingStream(String friendUid) {
    final chatId = getChatId(friendUid);
    return _db.collection('chats').doc(chatId).snapshots();
  }

  /// 🔹 WIPE DATA
  static Future<void> clearChat(String friendUid) async {
    final chatId = getChatId(friendUid);
    await _db.collection('chats').doc(chatId).update({
      'clearedAt_$myUid': FieldValue.serverTimestamp(),
      'lastMessage': "Chat Cleared",
    });
  }

  /// 🔹 DELETE SINGLE MESSAGE
  static Future<void> deleteMessage(String friendUid, String msgId) async {
    final chatId = getChatId(friendUid);
    await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(msgId)
        .update({
          'deletedBy': FieldValue.arrayUnion([myUid]),
        });
  }

  /// 🔹 GET UNREAD COUNT
  static Stream<int> getUnreadCount(String friendUid) {
    final chatId = getChatId(friendUid);
    return _db.collection('chats').doc(chatId).snapshots().map((doc) {
      if (!doc.exists) return 0;
      return doc.data()?['unread_$myUid'] ?? 0;
    });
  }
}
