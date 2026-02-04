import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:ui';
import '../services/chat_service.dart';
import '../services/friend_service.dart';

class ChatScreen extends StatefulWidget {
  final String friendUid;
  const ChatScreen({super.key, required this.friendUid});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final String myUid = FirebaseAuth.instance.currentUser!.uid;
  bool _isTyping = false;

  // 🔥 OPTIMISTIC UI VARIABLES (For Instant Feedback)
  DateTime? _localWipeTime;
  final Set<String> _localDeletedIds = {};

  void _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    _controller.clear();
    _setTyping(false);
    await ChatService.sendMessage(widget.friendUid, text);
  }

  void _setTyping(bool typing) {
    if (_isTyping == typing) return;
    _isTyping = typing;
    ChatService.setTyping(widget.friendUid, typing);
  }

  void _showMessageOptions(String docId, bool isMe) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E24).withOpacity(0.95),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
          border: Border.all(color: Colors.white10),
        ),
        child: Wrap(
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline,
                color: Colors.redAccent,
              ),
              title: const Text(
                "Delete Message",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: const Text(
                "Removes it from your view only",
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
              onTap: () {
                // 🔥 INSTANT UI UPDATE
                setState(() {
                  _localDeletedIds.add(docId);
                });
                Navigator.pop(context);
                ChatService.deleteMessage(widget.friendUid, docId);
                HapticFeedback.mediumImpact();
              },
            ),
            if (isMe)
              ListTile(
                leading: const Icon(Icons.copy, color: Colors.white70),
                title: const Text(
                  "Copy Text",
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _confirmUnfriend() {
    showDialog(
      context: context,
      builder: (context) => _NeonDialog(
        title: "TERMINATE LINK?",
        icon: Icons.person_remove_alt_1,
        color: Colors.redAccent,
        content: "This agent will be removed from your squad permanently.",
        onConfirm: () async {
          await FriendService.unfriend(widget.friendUid);
          if (mounted) {
            Navigator.pop(context);
            Navigator.pop(context);
          }
        },
        confirmText: "TERMINATE",
      ),
    );
  }

  void _confirmClear() {
    showDialog(
      context: context,
      builder: (context) => _NeonDialog(
        title: "WIPE PROTOCOL",
        icon: Icons.cleaning_services,
        color: Colors.orangeAccent,
        content:
            "Clear chat history on YOUR device? \nThe other agent will still retain the data.",
        onConfirm: () async {
          // 🔥 INSTANT UI UPDATE (Fixes Flicker)
          setState(() {
            _localWipeTime = DateTime.now();
          });
          Navigator.pop(context); // Close dialog immediately
          await ChatService.clearChat(widget.friendUid); // Sync background
        },
        confirmText: "EXECUTE WIPE",
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: AppBar(
              backgroundColor: const Color(0xFF0F2027).withOpacity(0.7),
              elevation: 0,
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: 20,
                ),
                onPressed: () => Navigator.pop(context),
              ),
              title: FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('users')
                    .doc(widget.friendUid)
                    .get(),
                builder: (context, snapshot) {
                  String name = "Loading...";
                  if (snapshot.hasData && snapshot.data!.exists) {
                    final data = snapshot.data!.data() as Map<String, dynamic>;
                    name = data['fullName'] ?? data['name'] ?? "Agent";
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Colors.greenAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Text(
                            "SECURE LINK",
                            style: TextStyle(
                              color: Colors.greenAccent,
                              fontSize: 10,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
              actions: [
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.white),
                  color: const Color(0xFF1E1E24),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.white.withOpacity(0.1)),
                  ),
                  onSelected: (value) {
                    if (value == 'clear') _confirmClear();
                    if (value == 'unfriend') _confirmUnfriend();
                  },
                  itemBuilder: (BuildContext context) => [
                    _popupItem(
                      'clear',
                      Icons.delete_sweep,
                      "Wipe Data",
                      Colors.orangeAccent,
                    ),
                    _popupItem(
                      'unfriend',
                      Icons.person_off,
                      "Unfriend Agent",
                      Colors.redAccent,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            // 🔥 STREAM 1: LISTEN TO CHAT SETTINGS (ClearedAt)
            child: StreamBuilder<DocumentSnapshot>(
              stream: ChatService.chatMetadataStream(widget.friendUid),
              builder: (context, metaSnap) {
                Timestamp? serverClearedAt;
                if (metaSnap.hasData && metaSnap.data!.exists) {
                  final data = metaSnap.data!.data() as Map<String, dynamic>;
                  serverClearedAt = data['clearedAt_$myUid'] as Timestamp?;
                }

                // Decide which cutoff to use (Local instant one vs Server verified one)
                DateTime? cutoff;
                if (serverClearedAt != null) {
                  cutoff = serverClearedAt.toDate();
                }
                // If we just wiped locally, override server time to prevent flicker
                if (_localWipeTime != null) {
                  if (cutoff == null || _localWipeTime!.isAfter(cutoff)) {
                    cutoff = _localWipeTime;
                  }
                }

                // 🔥 STREAM 2: LISTEN TO RAW MESSAGES
                return StreamBuilder<QuerySnapshot>(
                  stream: ChatService.messagesStream(widget.friendUid),
                  builder: (context, msgSnap) {
                    if (!msgSnap.hasData)
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF4CC9F0),
                        ),
                      );

                    final allDocs = msgSnap.data!.docs;

                    // 🔥 CLIENT SIDE FILTERING (Fast & Flicker Free)
                    final visibleMessages = allDocs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;

                      // 1. Check Delete
                      if (_localDeletedIds.contains(doc.id)) return false;
                      List deletedBy = data['deletedBy'] ?? [];
                      if (deletedBy.contains(myUid)) return false;

                      // 2. Check Wipe
                      if (cutoff != null && data['timestamp'] != null) {
                        Timestamp msgTime = data['timestamp'];
                        if (msgTime.toDate().isBefore(cutoff)) return false;
                      }

                      return true;
                    }).toList();

                    if (visibleMessages.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.lock_outline,
                              size: 60,
                              color: Colors.white.withOpacity(0.1),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              "ENCRYPTED CHANNEL ESTABLISHED",
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.3),
                                letterSpacing: 2,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    ChatService.markMessagesSeen(widget.friendUid);

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 100, 16, 20),
                      reverse: true,
                      itemCount: visibleMessages.length,
                      itemBuilder: (context, index) {
                        final doc = visibleMessages[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final isMe = data['sender'] == myUid;
                        return GestureDetector(
                          onLongPress: () {
                            HapticFeedback.heavyImpact();
                            _showMessageOptions(doc.id, isMe);
                          },
                          child: _AnimatedMessageBubble(
                            text: data['text'],
                            isMe: isMe,
                            status: data['status'] ?? 'sent',
                            index: index,
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
          // ... (Typing Indicator & Input Bar - Same as before)
          Column(
            children: [
              StreamBuilder<DocumentSnapshot>(
                stream: ChatService.typingStream(widget.friendUid),
                builder: (context, snapshot) {
                  if (snapshot.hasData && snapshot.data!.exists) {
                    final data = snapshot.data!.data() as Map<String, dynamic>;
                    if (data['typing_${widget.friendUid}'] == true) {
                      return const Padding(
                        padding: EdgeInsets.only(left: 24, bottom: 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            "Incoming transmission...",
                            style: TextStyle(
                              color: Color(0xFF4CC9F0),
                              fontSize: 10,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      );
                    }
                  }
                  return const SizedBox.shrink();
                },
              ),
              ClipRRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F2027).withOpacity(0.9),
                      border: const Border(
                        top: BorderSide(color: Colors.white10),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: TextField(
                              controller: _controller,
                              onChanged: (v) => _setTyping(v.isNotEmpty),
                              style: const TextStyle(color: Colors.white),
                              decoration: const InputDecoration(
                                hintText: "Enter directive...",
                                hintStyle: TextStyle(color: Colors.white30),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 14,
                                ),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: _send,
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF4CC9F0), Color(0xFF00B4D8)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF4CC9F0,
                                  ).withOpacity(0.4),
                                  blurRadius: 10,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _popupItem(
    String value,
    IconData icon,
    String text,
    Color color,
  ) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }
}

class _AnimatedMessageBubble extends StatelessWidget {
  final String text;
  final bool isMe;
  final String status;
  final int index;
  const _AnimatedMessageBubble({
    required this.text,
    required this.isMe,
    required this.status,
    required this.index,
  });
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + (index < 5 ? index * 50 : 0)),
      curve: Curves.easeOutBack,
      builder: (context, value, child) => Transform.translate(
        offset: Offset(0, 20 * (1 - value)),
        child: Opacity(opacity: value, child: child),
      ),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: isMe
                  ? const Radius.circular(20)
                  : const Radius.circular(0),
              bottomRight: isMe
                  ? const Radius.circular(0)
                  : const Radius.circular(20),
            ),
            gradient: isMe
                ? const LinearGradient(
                    colors: [Color(0xFF4CC9F0), Color(0xFF0096C7)],
                  )
                : LinearGradient(
                    colors: [
                      const Color(0xFF2C2C35),
                      const Color(0xFF2C2C35).withOpacity(0.8),
                    ],
                  ),
            boxShadow: isMe
                ? [
                    BoxShadow(
                      color: const Color(0xFF4CC9F0).withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  height: 1.3,
                ),
              ),
              if (isMe) ...[
                const SizedBox(height: 4),
                Icon(
                  status == 'seen' ? Icons.done_all : Icons.done,
                  size: 14,
                  color: status == 'seen' ? Colors.black45 : Colors.white60,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NeonDialog extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String content;
  final VoidCallback onConfirm;
  final String confirmText;
  const _NeonDialog({
    required this.title,
    required this.icon,
    required this.color,
    required this.content,
    required this.onConfirm,
    required this.confirmText,
  });
  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: AlertDialog(
        backgroundColor: const Color(0xFF1E1E24).withOpacity(0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: color.withOpacity(0.3)),
        ),
        title: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        content: Text(content, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CANCEL", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: onConfirm,
            child: Text(
              confirmText,
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
