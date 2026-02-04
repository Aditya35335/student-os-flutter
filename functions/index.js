const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

/* 🔔 NEW CHAT MESSAGE */
exports.onNewMessage = functions.firestore
  .document("chats/{chatId}/messages/{msgId}")
  .onCreate(async (snap, context) => {
    const msg = snap.data();
    const chatId = context.params.chatId;

    const chatDoc = await admin.firestore().collection("chats").doc(chatId).get();
    if (!chatDoc.exists) return;

    const participants = chatDoc.data().participants || [];
    const receiverUid = participants.find((u) => u !== msg.sender);
    if (!receiverUid) return;

    const userDoc = await admin.firestore().collection("users").doc(receiverUid).get();
    const token = userDoc.data()?.fcmToken;
    if (!token) return;

    await admin.messaging().send({
      token,
      notification: {
        title: "💬 New Message",
        body: msg.text,
      },
      data: {
        type: "chat",
        senderUid: msg.sender,
      },
    });
  });

/* 🔔 FRIEND REQUEST RECEIVED */
exports.onFriendRequest = functions.firestore
  .document("users/{uid}/friend_requests/{senderUid}")
  .onCreate(async (snap, context) => {
    const uid = context.params.uid;

    const userDoc = await admin.firestore().collection("users").doc(uid).get();
    const token = userDoc.data()?.fcmToken;
    if (!token) return;

    await admin.messaging().send({
      token,
      notification: {
        title: "👤 Friend Request",
        body: "Someone wants to connect with you",
      },
      data: {
        type: "friend_request",
      },
    });
  });

/* 🔔 FRIEND REQUEST ACCEPTED */
exports.onFriendAccepted = functions.firestore
  .document("users/{uid}/friends/{friendUid}")
  .onCreate(async (snap, context) => {
    const friendUid = context.params.friendUid;

    const userDoc = await admin.firestore().collection("users").doc(friendUid).get();
    const token = userDoc.data()?.fcmToken;
    if (!token) return;

    await admin.messaging().send({
      token,
      notification: {
        title: "✅ Request Accepted",
        body: "You are now connected",
      },
      data: {
        type: "friend_accept",
      },
    });
  });
