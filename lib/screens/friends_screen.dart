import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/friend_service.dart';
import '../services/chat_service.dart'; // 🔥 Import ChatService
import 'friend_requests_screen.dart';
import 'chat_screen.dart';
import 'friend_profile_screen.dart';
import 'agent_badge_screen.dart';
import 'scanner_screen.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  String _myAgentId = "LOADING...";
  late Stream<QuerySnapshot> _friendsStream;

  @override
  void initState() {
    super.initState();
    _loadMyAgentId();
    _friendsStream = FriendService.friendsStream();
  }

  Future<void> _loadMyAgentId() async {
    String? id = await FriendService.getMyAppUserId();
    if (mounted) setState(() => _myAgentId = id ?? "ERROR");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.greenAccent),
        title: const Text(
          "SQUAD NETWORK",
          style: TextStyle(
            letterSpacing: 2,
            fontWeight: FontWeight.bold,
            color: Colors.greenAccent,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code, color: Colors.white),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AgentBadgeScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ScannerScreen()),
            ),
          ),
          StreamBuilder<QuerySnapshot>(
            stream: FriendService.incomingRequestsStream(),
            builder: (context, snapshot) {
              final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.notifications_none,
                      color: Colors.greenAccent,
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FriendRequestsScreen(),
                        ),
                      );
                    },
                  ),
                  if (count > 0)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: Color(0xFFF72585),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          "$count",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.greenAccent,
        child: const Icon(Icons.person_add, color: Colors.black),
        onPressed: () => _showAddFriendDialog(context),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: BoxDecoration(
              color: Colors.greenAccent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.greenAccent.withOpacity(0.3)),
            ),
            child: Column(
              children: [
                const Text(
                  "YOUR AGENT ID",
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 10,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 5),
                SelectableText(
                  _myAgentId,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  "Tap QR icon above to share badge",
                  style: TextStyle(color: Colors.greenAccent, fontSize: 10),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _friendsStream,
              builder: (context, snapshot) {
                if (!snapshot.hasData)
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.greenAccent),
                  );
                final friends = snapshot.data!.docs;
                if (friends.isEmpty) return _emptyState();

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: friends.length,
                  itemBuilder: (context, index) {
                    return _AnimatedFriendTile(
                      friendUid: friends[index].id,
                      index: index,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.people_outline, size: 70, color: Colors.white24),
          SizedBox(height: 14),
          Text(
            "No allies recruited yet.",
            style: TextStyle(color: Colors.white38, fontSize: 16),
          ),
        ],
      ),
    );
  }

  void _showAddFriendDialog(BuildContext context) {
    // ... (Your existing dialog code remains the same, I won't repeat it to save space unless you need it) ...
    // Assuming you have the dialog code from previous steps. If not, I can paste it again.
    // For brevity, I'll paste just the tile update below.
    // ...
    // COPY PASTE THE DIALOG CODE FROM PREVIOUS ANSWERS IF NEEDED
    TextEditingController idCtrl = TextEditingController();
    bool isSearching = false;
    Map<String, dynamic>? foundUser;
    String? errorMessage;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            Future<void> searchUser(String input) async {
              if (input.length != 10) {
                setState(() {
                  foundUser = null;
                  errorMessage = null;
                });
                return;
              }
              setState(() {
                isSearching = true;
                errorMessage = null;
                foundUser = null;
              });
              try {
                final user = await FriendService.getAgentInfo(input);
                setState(() {
                  isSearching = false;
                  if (user != null) {
                    foundUser = user;
                  } else {
                    errorMessage = "Agent not found.";
                  }
                });
              } catch (e) {
                setState(() {
                  isSearching = false;
                  errorMessage = "Error searching.";
                });
              }
            }

            String displayName = "Unknown";
            ImageProvider? bgImage;
            if (foundUser != null) {
              String rawName =
                  foundUser!['fullName'] ?? foundUser!['name'] ?? "";
              displayName = (rawName.isEmpty || rawName.contains('@'))
                  ? "Agent ${foundUser!['appUserId']}"
                  : rawName;
              bgImage = (foundUser!['photoURL'] != null)
                  ? NetworkImage(foundUser!['photoURL'])
                  : AssetImage(
                      "assets/avatars/${foundUser!['avatar'] ?? 'anime1'}.png",
                    );
            }
            return AlertDialog(
              backgroundColor: const Color(0xFF1E1E1E),
              title: const Text(
                "RECRUIT AGENT",
                style: TextStyle(color: Colors.greenAccent),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: idCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'monospace',
                      fontSize: 18,
                    ),
                    maxLength: 10,
                    onChanged: (val) => searchUser(val),
                    decoration: const InputDecoration(
                      hintText: "Enter 10-Digit ID",
                      hintStyle: TextStyle(color: Colors.white30),
                      counterText: "",
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.greenAccent),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                          color: Colors.greenAccent,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (isSearching)
                    const SizedBox(
                      height: 40,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: Colors.greenAccent,
                        ),
                      ),
                    )
                  else if (errorMessage != null)
                    Text(
                      errorMessage!,
                      style: const TextStyle(color: Colors.redAccent),
                    )
                  else if (foundUser != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.greenAccent),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.greenAccent,
                            backgroundImage: bgImage,
                            child: bgImage == null
                                ? const Icon(Icons.person, color: Colors.black)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const Text(
                                  "Identity Verified",
                                  style: TextStyle(
                                    color: Colors.greenAccent,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.check_circle,
                            color: Colors.greenAccent,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    "CANCEL",
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  onPressed: foundUser == null
                      ? null
                      : () async {
                          try {
                            await FriendService.sendFriendRequest(
                              idCtrl.text.trim(),
                            );
                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Request Sent Successfully!"),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted)
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    e.toString().replaceAll("Exception: ", ""),
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.greenAccent,
                    disabledBackgroundColor: Colors.greenAccent.withOpacity(
                      0.3,
                    ),
                  ),
                  child: const Text(
                    "ADD",
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _AnimatedFriendTile extends StatefulWidget {
  final String friendUid;
  final int index;
  const _AnimatedFriendTile({required this.friendUid, required this.index});
  @override
  State<_AnimatedFriendTile> createState() => _AnimatedFriendTileState();
}

class _AnimatedFriendTileState extends State<_AnimatedFriendTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      lowerBound: 0.95,
      upperBound: 1,
    )..value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openChat() {
    // 🔥 Reset count on open is handled in ChatScreen init, but good to be safe
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(friendUid: widget.friendUid),
      ),
    );
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FriendProfileScreen(friendUid: widget.friendUid),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + widget.index * 40),
      builder: (context, value, child) => Transform.translate(
        offset: Offset(0, 30 * (1 - value)),
        child: Opacity(opacity: value, child: child),
      ),
      child: ScaleTransition(
        scale: _controller,
        child: GestureDetector(
          onTap: _openChat,
          onTapDown: (_) => _controller.reverse(),
          onTapUp: (_) => _controller.forward(),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E1E24), Color(0xFF2C2C35)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white10),
            ),
            child: FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(widget.friendUid)
                  .get(),
              builder: (context, snapshot) {
                String name = "Loading...";
                ImageProvider? bgImage;

                if (snapshot.hasData && snapshot.data!.exists) {
                  var d = snapshot.data!.data() as Map<String, dynamic>;
                  String rawName = d['fullName'] ?? d['name'] ?? "";
                  name = (rawName.isEmpty || rawName.contains('@'))
                      ? "Agent ${d['appUserId']}"
                      : rawName;
                  bgImage = (d['photoURL'] != null)
                      ? NetworkImage(d['photoURL'])
                      : AssetImage(
                          "assets/avatars/${d['avatar'] ?? 'anime1'}.png",
                        );
                }

                // 🔥 STREAM FOR BADGES
                return StreamBuilder<int>(
                  stream: ChatService.getUnreadCount(widget.friendUid),
                  builder: (context, countSnap) {
                    int unread = countSnap.data ?? 0;
                    return Row(
                      children: [
                        GestureDetector(
                          onTap: _openProfile,
                          child: CircleAvatar(
                            radius: 26,
                            backgroundColor: Colors.greenAccent,
                            backgroundImage: bgImage,
                            child: bgImage == null
                                ? const Icon(Icons.person, color: Colors.black)
                                : null,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                unread > 0
                                    ? "$unread New Messages"
                                    : "Tap to chat",
                                style: TextStyle(
                                  color: unread > 0
                                      ? Colors.greenAccent
                                      : Colors.white38,
                                  fontSize: 12,
                                  fontWeight: unread > 0
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // 🔥 BADGE UI
                        if (unread > 0)
                          Container(
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Colors.greenAccent,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              "$unread",
                              style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          )
                        else
                          const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                            color: Colors.white38,
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
