import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import '../services/friend_service.dart';

class FriendRequestsScreen extends StatefulWidget {
  const FriendRequestsScreen({super.key});

  @override
  State<FriendRequestsScreen> createState() => _FriendRequestsScreenState();
}

class _FriendRequestsScreenState extends State<FriendRequestsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          "FRIEND REQUESTS",
          style: TextStyle(
            letterSpacing: 2,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFF72585),
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white38,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
          tabs: const [
            Tab(text: "INCOMING"),
            Tab(text: "SENT"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_incomingRequests(), _sentRequests()],
      ),
    );
  }

  Widget _incomingRequests() {
    return StreamBuilder<QuerySnapshot>(
      stream: FriendService.incomingRequestsStream(),
      builder: (context, snapshot) {
        // 🔥 ERROR CHECK: Helps identify permission/index issues
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              "Error loading requests",
              style: TextStyle(color: Colors.red),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFF72585)),
          );
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return _emptyState("No incoming requests");
        }

        // 🔥 MANUAL SORT (Client-side)
        // This sorts new requests to the top, replacing the database .orderBy
        docs.sort((a, b) {
          Timestamp t1 = a['sentAt'] ?? Timestamp.now();
          Timestamp t2 = b['sentAt'] ?? Timestamp.now();
          return t2.compareTo(t1); // Descending
        });

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            return _UserRequestCard(
              uid: doc['uid'],
              status: 'incoming',
              onAccept: () async {
                HapticFeedback.mediumImpact();
                await FriendService.acceptFriendRequest(doc['uid']);
              },
              onReject: () async {
                HapticFeedback.lightImpact();
                await FriendService.rejectFriendRequest(doc['uid']);
              },
            );
          },
        );
      },
    );
  }

  Widget _sentRequests() {
    return StreamBuilder<QuerySnapshot>(
      stream: FriendService.sentRequestsStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              "Error loading sent requests",
              style: TextStyle(color: Colors.red),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFF72585)),
          );
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return _emptyState("No sent requests");
        }

        // 🔥 MANUAL SORT
        docs.sort((a, b) {
          Timestamp t1 = a['sentAt'] ?? Timestamp.now();
          Timestamp t2 = b['sentAt'] ?? Timestamp.now();
          return t2.compareTo(t1);
        });

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final status = data['status'] ?? 'pending';

            return _UserRequestCard(
              uid: doc['uid'],
              status: status,
              onReject: () async {
                HapticFeedback.lightImpact();
                await FriendService.cancelSentRequest(doc['uid']);
              },
            );
          },
        );
      },
    );
  }

  Widget _emptyState(String text) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.mark_email_read, size: 60, color: Colors.white10),
          const SizedBox(height: 15),
          Text(
            text,
            style: const TextStyle(color: Colors.white38, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

class _UserRequestCard extends StatelessWidget {
  final String uid;
  final String status;
  final VoidCallback? onAccept;
  final VoidCallback onReject;

  const _UserRequestCard({
    required this.uid,
    required this.status,
    this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
      builder: (context, snapshot) {
        String displayName = "Loading...";
        ImageProvider? bgImage;

        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;

          String rawName = data['fullName'] ?? data['name'] ?? "";
          if (rawName.isEmpty || rawName.contains('@')) {
            displayName = "Agent ${data['appUserId']}";
          } else {
            displayName = rawName;
          }

          // 🔥 FIXED IMAGE LOGIC
          if (data['photoURL'] != null) {
            bgImage = NetworkImage(data['photoURL']);
          } else {
            String av = data['avatar'] ?? "anime1";
            bgImage = AssetImage("assets/avatars/$av.png");
          }
        }

        Color statusColor = Colors.orangeAccent;
        String statusText = "PENDING";

        if (status == 'incoming') {
          statusColor = const Color(0xFFF72585);
          statusText = "REQUEST FROM";
        } else if (status == 'rejected') {
          statusColor = Colors.redAccent;
          statusText = "REJECTED";
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1E1E24), Color(0xFF2C2C35)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white10),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: statusColor,
                backgroundImage: bgImage,
                child: bgImage == null
                    ? const Icon(Icons.person, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 10,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      displayName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (status == 'incoming') ...[
                _iconButton(Icons.close, Colors.redAccent, onReject),
                const SizedBox(width: 10),
                _iconButton(Icons.check, Colors.greenAccent, onAccept!),
              ] else if (status == 'pending') ...[
                _iconButton(Icons.close, Colors.grey, onReject),
              ] else if (status == 'rejected') ...[
                _iconButton(Icons.delete_outline, Colors.redAccent, onReject),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _iconButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          shape: BoxShape.circle,
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}
