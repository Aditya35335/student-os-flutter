import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl/intl.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// 🔥 IMPORTS
import '../services/guide_service.dart';
import 'scanner_screen.dart';
import 'profile_screen.dart';
import 'login_screen.dart';
import 'subjects_screen.dart';
import 'schedule_screen.dart';
import 'daily_log_screen.dart';
import 'settings_screen.dart';
import 'help_screen.dart';
import 'presentation_screen.dart';
import 'friends_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  // 🔥 GUIDE KEYS
  final GlobalKey _scannerKey = GlobalKey();
  final GlobalKey _profileKey = GlobalKey();
  final GlobalKey _logKey = GlobalKey();
  final GlobalKey _escapeKey = GlobalKey();
  final GlobalKey _arsenalKey = GlobalKey();
  final GlobalKey _squadKey = GlobalKey();
  final GlobalKey _tabsKey = GlobalKey();
  final GlobalKey _listKey = GlobalKey(); // 🔥 NEW: For the list area

  Timer? _timer;
  Timer? _consoleTimer;
  String _statusHeader = "INITIALIZING LINK...";
  String _mainTimerText = "--:--:--";
  double _progressBar = 0.0;
  Color _themeColor = Colors.white;

  String _consoleText = "System Normal...";
  final List<String> _systemLogs = [
    "Encrypting local data...",
    "Syncing with HQ servers...",
    "Biometric scan: CLEAR",
    "Network latency: 12ms",
    "Optimizer: ONLINE",
  ];
  int _logIndex = 0;

  int _cpuLoad = 34;
  int _netStability = 98;
  int _bioStress = 12;

  Map<String, dynamic> _fullSchedule = {};
  bool _isLoadingSchedule = true;

  final String uid = FirebaseAuth.instance.currentUser!.uid;
  String _userAvatar = "anime1";
  String _avatarType = "asset";

  late AnimationController _dashboardPulseController;
  late AnimationController _eyeController;
  bool _showHistory = false;

  late Stream<QuerySnapshot> _tasksStream;
  late Stream<QuerySnapshot> _presentationsStream;

  @override
  void initState() {
    super.initState();
    _loadUserAvatar();
    _requestPermissions();

    _tasksStream = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tasks')
        .snapshots();
    _presentationsStream = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('presentations')
        .snapshots();

    _dashboardPulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
    _eyeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat(reverse: true);

    _fetchFullSchedule();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateTimerLogic();
      if (timer.tick % 5 == 0) _updateHoloMetrics();
    });

    _startNeuralConsole();

    // 🔥 TRIGGER GUIDE WITH ALL KEYS
    WidgetsBinding.instance.addPostFrameCallback((_) {
      GuideService.showHomeGuide(
        context,
        uid: uid,
        scannerKey: _scannerKey,
        profileKey: _profileKey,
        logKey: _logKey,
        escapeKey: _escapeKey,
        arsenalKey: _arsenalKey,
        squadKey: _squadKey,
        tabsKey: _tabsKey,
        listKey: _listKey, // 🔥 Passed
      );
    });
  }

  Future<void> _requestPermissions() async {
    try {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          FlutterLocalNotificationsPlugin()
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
      if (androidImplementation != null) {
        await androidImplementation.requestNotificationsPermission();
        await androidImplementation.requestExactAlarmsPermission();
      }
    } catch (e) {
      print("Permission Error: $e");
    }
  }

  void _startNeuralConsole() {
    _consoleTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!mounted) return;
      setState(() {
        _logIndex = (_logIndex + 1) % _systemLogs.length;
        _consoleText = _systemLogs[_logIndex];
      });
    });
  }

  void _updateHoloMetrics() {
    if (!mounted) return;
    setState(() {
      _netStability = 95 + Random().nextInt(5);
      _bioStress = Random().nextInt(20);
      _cpuLoad = 30 + Random().nextInt(20);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _consoleTimer?.cancel();
    _dashboardPulseController.dispose();
    _eyeController.dispose();
    super.dispose();
  }

  Future<void> _nav(Widget page) async {
    await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.1),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
      ),
    );
    _fetchFullSchedule();
    _loadUserAvatar();
    _updateTimerLogic(force: true);
  }

  Future<void> _loadUserAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userAvatar = prefs.getString("avatar") ?? "anime1";
      _avatarType = prefs.getString("avatarType") ?? "asset";
    });
  }

  ImageProvider _getAvatarImage() {
    if (_avatarType == 'local') return FileImage(File(_userAvatar));
    return AssetImage("assets/avatars/$_userAvatar.png");
  }

  Future<void> _fetchFullSchedule() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      if (doc.exists && doc.data()!.containsKey('schedule')) {
        if (mounted) {
          setState(() {
            _fullSchedule = Map<String, dynamic>.from(doc.data()!['schedule']);
            _isLoadingSchedule = false;
          });
        }
        _updateTimerLogic(force: true);
      }
    } catch (e) {
      print("Error fetching schedule: $e");
    }
  }

  void _updateTimerLogic({bool force = false}) {
    if (_isLoadingSchedule) return;
    final now = DateTime.now();
    final todayKey = DateFormat('EEEE').format(now);
    final todayData = _fullSchedule[todayKey];

    String newHeader;
    String newTimer;
    double newProgress;
    Color newColor;

    if (todayData == null || todayData['enabled'] == false) {
      newHeader = "HOLIDAY PROTOCOL";
      newTimer = "ENJOY FREEDOM";
      newProgress = 0.0;
      newColor = Colors.greenAccent;
    } else {
      final startParts = todayData['start'].split(':');
      final endParts = todayData['end'].split(':');
      final startTime = DateTime(
        now.year,
        now.month,
        now.day,
        int.parse(startParts[0]),
        int.parse(startParts[1]),
      );
      final endTime = DateTime(
        now.year,
        now.month,
        now.day,
        int.parse(endParts[0]),
        int.parse(endParts[1]),
      );

      if (now.isBefore(startTime)) {
        final diff = startTime.difference(now);
        newHeader = "WAKE UP AGENT";
        newTimer = _formatDuration(diff);
        newProgress = 0.0;
        newColor = Colors.orangeAccent;
      } else if (now.isAfter(endTime)) {
        newHeader = "MISSION STATUS";
        newTimer = "FREEDOM";
        newProgress = 1.0;
        newColor = const Color(0xFF4CC9F0);
      } else {
        final total = endTime.difference(startTime).inSeconds;
        final elapsed = now.difference(startTime).inSeconds;
        final remaining = endTime.difference(now);
        newHeader = "TIME TO ESCAPE";
        newTimer = _formatDuration(remaining);
        newProgress = elapsed / total;
        newColor = remaining.inHours < 3
            ? Colors.redAccent
            : const Color(0xFFF72585);
      }
    }

    if (force || newTimer != _mainTimerText || newHeader != _statusHeader) {
      if (mounted)
        setState(() {
          _statusHeader = newHeader;
          _mainTimerText = newTimer;
          _progressBar = newProgress;
          _themeColor = newColor;
        });
    }
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    return "${twoDigits(d.inHours)}:${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))}";
  }

  Future<void> _refreshData() async {
    await _fetchFullSchedule();
  }

  Future<void> _updateStatus(
    String collection,
    String docId,
    String newStatus,
  ) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection(collection)
        .doc(docId)
        .set({'status': newStatus}, SetOptions(merge: true));
  }

  Future<void> _restoreItem(Map<String, dynamic> data) async {
    String collection = data['collection'] ?? 'tasks';
    data.remove('id');
    data.remove('collection');
    data.remove('isPres');
    if (collection == 'tasks') {
      data['subjectName'] = data['subjectName'] ?? "Restored Task";
      data['description'] = data['description'] ?? "Details recovered";
      data['type'] = data['type'] ?? "Assignment";
      if (data['dueDate'] == null)
        data['dueDate'] = Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 1)),
        );
    } else if (collection == 'presentations') {
      data.remove('subjectName');
      data.remove('description');
      data.remove('type');
    }
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection(collection)
        .add(data);
  }

  Future<void> _deleteItem(
    String collection,
    String docId,
    Map<String, dynamic> data,
  ) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection(collection)
        .doc(docId)
        .delete();
    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            "Mission Deleted",
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF1E1E24),
          action: SnackBarAction(
            label: "UNDO",
            textColor: Colors.orangeAccent,
            onPressed: () => _restoreItem(data),
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _toggleWritten(
    String collection,
    String docId,
    bool currentVal,
  ) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection(collection)
        .doc(docId)
        .set({'isWritten': !currentVal}, SetOptions(merge: true));
  }

  Future<void> _togglePrints(
    String collection,
    String docId,
    bool currentVal,
  ) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection(collection)
        .doc(docId)
        .set({'printsDone': !currentVal}, SetOptions(merge: true));
  }

  void _showEditDialog(Map<String, dynamic> data) {
    if (data['collection'] == 'presentations') return;
    DateTime selectedDate = data['dueDate'] is Timestamp
        ? (data['dueDate'] as Timestamp).toDate()
        : data['dueDate'];
    String selectedType = data['type'] ?? 'Assignment';
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1E1E1E),
              title: const Text(
                "EDIT INTEL",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Mission Type:",
                        style: TextStyle(color: Colors.white70),
                      ),
                      DropdownButton<String>(
                        dropdownColor: const Color(0xFF2C2C35),
                        value: selectedType,
                        underline: Container(),
                        icon: const Icon(
                          Icons.arrow_drop_down,
                          color: Color(0xFF4CC9F0),
                        ),
                        items: ['Assignment', 'Practical']
                            .map(
                              (String val) => DropdownMenuItem<String>(
                                value: val,
                                child: Text(
                                  val,
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => selectedType = val);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 365),
                        ),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        builder: (context, child) => Theme(
                          data: ThemeData.dark().copyWith(
                            colorScheme: const ColorScheme.dark(
                              primary: Color(0xFF4CC9F0),
                              onPrimary: Colors.black,
                              surface: Color(0xFF1E1E24),
                            ),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) setState(() => selectedDate = picked);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Deadline:",
                            style: TextStyle(color: Colors.white70),
                          ),
                          Text(
                            DateFormat('MMM d, yyyy').format(selectedDate),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                if (!isSaving)
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      "CANCEL",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CC9F0),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          setState(() => isSaving = true);
                          try {
                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(uid)
                                .collection('tasks')
                                .doc(data['id'])
                                .update({
                                  'type': selectedType,
                                  'dueDate': Timestamp.fromDate(selectedDate),
                                  'printsNeeded': selectedType == 'Practical'
                                      ? (data['printsNeeded'] ?? false)
                                      : false,
                                });
                            if (context.mounted && Navigator.canPop(context))
                              Navigator.pop(context);
                          } catch (e) {
                            setState(() => isSaving = false);
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : const Text(
                          "UPDATE",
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        title: const Text(
          "StudentOS",
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          AnimatedBuilder(
            animation: _eyeController,
            builder: (context, child) {
              double dx = sin(_eyeController.value * 2 * pi) * 3;
              bool isBlinking = (_eyeController.value > 0.95);
              return Transform.translate(
                offset: Offset(dx, 0),
                child: IconButton(
                  key: _scannerKey,
                  icon: Icon(
                    isBlinking ? Icons.visibility_off : Icons.remove_red_eye,
                    color: const Color(0xFF4CC9F0).withOpacity(0.8),
                  ),
                  onPressed: () => _nav(const ScannerScreen()),
                ),
              );
            },
          ),
          GestureDetector(
            onTap: _showCommandMenu,
            child: Container(
              key: _profileKey, // 🔥 KEY ATTACHED
              margin: const EdgeInsets.only(right: 15, left: 10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24, width: 2),
              ),
              child: CircleAvatar(
                radius: 18,
                backgroundImage: _getAvatarImage(),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildMainDashboard(),
              _buildNeuralTerminal(),
              const SizedBox(height: 25),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      key: _logKey,
                      child: _AnimatedButton(
                        label: "Log Intel",
                        icon: Icons.assignment_turned_in,
                        color: Colors.orangeAccent,
                        onTap: () => _nav(const DailyLogScreen()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      key: _escapeKey,
                      child: _AnimatedButton(
                        label: "Escape",
                        icon: Icons.timer,
                        color: const Color(0xFFF72585),
                        onTap: () => _nav(const ScheduleScreen()),
                      ),
                    ),
                  ), // 🔥 KEY ATTACHED
                  const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      key: _arsenalKey,
                      child: _AnimatedButton(
                        label: "Arsenal",
                        icon: Icons.auto_stories,
                        color: const Color(0xFF4CC9F0),
                        onTap: () => _nav(const SubjectsScreen()),
                      ),
                    ),
                  ), // 🔥 KEY ATTACHED
                  const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      key: _squadKey,
                      child: _PixelRunnerButton(
                        label: "Squad",
                        color: Colors.greenAccent,
                        onTap: () => _nav(const FriendsScreen()),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              // 🔥 TABS AREA
              Container(
                key: _tabsKey,
                child: Row(
                  children: [
                    _tabButton("ACTIVE MISSIONS", !_showHistory, () {
                      if (_showHistory) setState(() => _showHistory = false);
                    }),
                    const SizedBox(width: 20),
                    _tabButton("MISSION LOG", _showHistory, () {
                      if (!_showHistory) setState(() => _showHistory = true);
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 15),
              // 🔥 LIST AREA WRAPPED WITH KEY
              Expanded(
                child: Container(
                  key: _listKey, // 🔥 KEY ATTACHED
                  child: RefreshIndicator(
                    onRefresh: _refreshData,
                    color: const Color(0xFF4CC9F0),
                    backgroundColor: const Color(0xFF1E1E24),
                    child: StreamBuilder<QuerySnapshot>(
                      stream: _tasksStream,
                      builder: (context, taskSnap) {
                        if (taskSnap.hasError)
                          return const Center(
                            child: Text(
                              "ACCESS DENIED",
                              style: TextStyle(color: Colors.redAccent),
                            ),
                          );
                        return StreamBuilder<QuerySnapshot>(
                          stream: _presentationsStream,
                          builder: (context, presSnap) {
                            if (!taskSnap.hasData && !presSnap.hasData)
                              return const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white10,
                                ),
                              );
                            final tasks = taskSnap.hasData
                                ? taskSnap.data!.docs
                                : [];
                            final presentations = presSnap.hasData
                                ? presSnap.data!.docs
                                : [];
                            final List<Map<String, dynamic>> allItems = [];
                            for (var doc in tasks) {
                              final data = doc.data() as Map<String, dynamic>;
                              data['id'] = doc.id;
                              data['collection'] = 'tasks';
                              data['isPres'] = false;
                              data['subjectName'] =
                                  data['subjectName'] ?? "Unknown Mission";
                              data['description'] = data['description'] ?? "";
                              data['type'] = data['type'] ?? "Assignment";
                              if (data['status'] == null)
                                data['status'] = 'Pending';
                              if (data['isWritten'] == null)
                                data['isWritten'] = false;
                              if (data['printsDone'] == null)
                                data['printsDone'] = false;
                              allItems.add(data);
                            }
                            for (var doc in presentations) {
                              final data = doc.data() as Map<String, dynamic>;
                              data['id'] = doc.id;
                              data['collection'] = 'presentations';
                              data['isPres'] = true;
                              data['subjectName'] = data['subject'];
                              data['type'] = "PRESENTATION";
                              data['description'] = "Topic: ${data['topic']}";
                              data['dueDate'] = data['date'];
                              if (data['status'] == null)
                                data['status'] = 'Pending';
                              if (data['isWritten'] == null)
                                data['isWritten'] = false;
                              allItems.add(data);
                            }
                            final filtered = allItems.where((item) {
                              final status = item['status'];
                              return _showHistory
                                  ? status == 'Completed'
                                  : status != 'Completed';
                            }).toList();
                            filtered.sort((a, b) {
                              Timestamp t1 = a['dueDate'] is Timestamp
                                  ? a['dueDate']
                                  : Timestamp.fromDate(a['dueDate']);
                              Timestamp t2 = b['dueDate'] is Timestamp
                                  ? b['dueDate']
                                  : Timestamp.fromDate(b['dueDate']);
                              return _showHistory
                                  ? t2.compareTo(t1)
                                  : t1.compareTo(t2);
                            });
                            if (filtered.isEmpty) return _emptyState();
                            return ListView.builder(
                              itemCount: filtered.length,
                              itemBuilder: (context, index) =>
                                  _buildUnifiedCard(filtered[index]),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUnifiedCard(Map<String, dynamic> data) {
    final bool isPres = data['isPres'];
    final bool isWritten = data['isWritten'] ?? false;
    final bool printsNeeded = data['printsNeeded'] ?? false;
    final bool printsDone = data['printsDone'] ?? false;
    final String typeLabel =
        data['type'] ?? (isPres ? "PRESENTATION" : "ASSIGNMENT");
    final Timestamp ts = data['dueDate'] is Timestamp
        ? data['dueDate']
        : Timestamp.fromDate(data['dueDate']);
    final DateTime date = ts.toDate();
    final now = DateTime.now();
    final diff = date.difference(now);
    Color accentColor;
    String timeText;
    if (_showHistory) {
      accentColor = Colors.green;
      timeText = "Completed";
    } else {
      if (diff.isNegative) {
        accentColor = Colors.red;
        timeText = "⚠️ OVERDUE";
      } else if (diff.inHours < 24) {
        accentColor = Colors.orangeAccent;
        timeText = "⏳ ${_formatDuration(diff)} LEFT";
      } else {
        accentColor = const Color(0xFF4CC9F0);
        timeText = "${diff.inDays} Days Left";
      }
    }

    return Dismissible(
      key: Key(data['id']),
      background: Container(
        color: Colors.green,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        child: const Icon(Icons.check, color: Colors.white),
      ),
      secondaryBackground: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (direction) {
        if (direction == DismissDirection.startToEnd) {
          _updateStatus(
            data['collection'],
            data['id'],
            _showHistory ? 'Pending' : 'Completed',
          );
        } else {
          _deleteItem(data['collection'], data['id'], data);
        }
      },
      child: GestureDetector(
        onTap: () => _showEditDialog(data),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E24),
            borderRadius: BorderRadius.circular(16),
            border: Border(left: BorderSide(color: accentColor, width: 4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      typeLabel.toUpperCase(),
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    timeText,
                    style: TextStyle(color: accentColor, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['subjectName'] ?? "Unknown",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            decoration: _showHistory
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        Text(
                          data['description'] ?? "",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      GestureDetector(
                        onTap: () => _toggleWritten(
                          data['collection'],
                          data['id'],
                          isWritten,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isWritten
                                ? Colors.green
                                : Colors.transparent,
                            border: Border.all(
                              color: isWritten ? Colors.green : Colors.grey,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            Icons.edit,
                            size: 16,
                            color: isWritten ? Colors.white : Colors.grey,
                          ),
                        ),
                      ),
                      if (printsNeeded) ...[
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () => _togglePrints(
                            data['collection'],
                            data['id'],
                            printsDone,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: printsDone
                                  ? Colors.blueAccent
                                  : Colors.transparent,
                              border: Border.all(
                                color: printsDone
                                    ? Colors.blueAccent
                                    : Colors.grey,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.print,
                              size: 16,
                              color: printsDone ? Colors.white : Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNeuralTerminal() {
    return Container(
      margin: const EdgeInsets.only(top: 15),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0F2027),
        border: Border(
          bottom: BorderSide(color: _themeColor.withOpacity(0.5), width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.terminal, color: _themeColor, size: 16),
              const SizedBox(width: 10),
              SizedBox(
                width: 200,
                child: Text(
                  "> $_consoleText",
                  style: const TextStyle(
                    color: Colors.white70,
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Row(
            children: [
              _miniStat("CPU", "$_cpuLoad%", Colors.orangeAccent),
              const SizedBox(width: 8),
              _miniStat("NET", "$_netStability%", Colors.greenAccent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(color: color.withOpacity(0.7), fontSize: 8),
        ),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _tabButton(String label, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.only(bottom: 5),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isActive ? _themeColor : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.white24,
            fontWeight: FontWeight.bold,
            fontSize: 12,
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }

  Widget _buildMainDashboard() {
    return AnimatedBuilder(
      animation: _dashboardPulseController,
      builder: (context, child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.3),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _themeColor.withOpacity(
              0.3 + (_dashboardPulseController.value * 0.2),
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: _themeColor.withOpacity(
                0.1 + (_dashboardPulseController.value * 0.1),
              ),
              blurRadius: 20,
            ),
          ],
        ),
        child: child,
      ),
      child: Column(
        children: [
          Text(
            _statusHeader,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 12,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _mainTimerText,
            style: TextStyle(
              color: _themeColor,
              fontSize: 48,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 15),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _progressBar,
              backgroundColor: Colors.white10,
              color: _themeColor,
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.4,
          child: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: 60,
                  color: Colors.white10,
                ),
                SizedBox(height: 10),
                Text(
                  "No Missions Found",
                  style: TextStyle(color: Colors.white38),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showCommandMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E).withOpacity(0.95),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              "AGENT IDENTITY",
              style: TextStyle(
                color: Colors.white54,
                letterSpacing: 2,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            _menuItem(
              Icons.badge,
              "Profile Data",
              () => _nav(const ProfileScreen()),
            ),
            _menuItem(
              Icons.mic_external_on,
              "Presentation Tracker",
              () => _nav(const PresentationScreen()),
              color: Colors.purpleAccent,
            ),
            _menuItem(
              Icons.settings,
              "System Settings",
              () => _nav(const SettingsScreen()),
            ),
            _menuItem(
              Icons.help_outline,
              "Field Manual",
              () => _nav(const HelpScreen()),
            ),
            const Divider(color: Colors.white10),
            _menuItem(
              Icons.power_settings_new,
              "Abort Mission",
              _confirmLogout,
              color: Colors.redAccent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuItem(
    IconData icon,
    String text,
    VoidCallback onTap, {
    Color color = Colors.white,
  }) => ListTile(
    leading: Icon(icon, color: color),
    title: Text(
      text,
      style: TextStyle(color: color, fontWeight: FontWeight.bold),
    ),
    onTap: () {
      Navigator.pop(context);
      onTap();
    },
  );
  Future<void> _confirmLogout() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text(
          "Confirm Abort",
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          "Are you sure?",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await FirebaseAuth.instance.signOut();
              await GoogleSignIn().signOut();
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              if (mounted)
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
            },
            child: const Text(
              "LOGOUT",
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _AnimatedButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  @override
  State<_AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<_AnimatedButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.95).animate(_controller);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          height: 90,
          decoration: BoxDecoration(
            color: widget.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: widget.color.withOpacity(0.3)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, color: widget.color, size: 28),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  child: Text(
                    widget.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PixelRunnerButton extends StatefulWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _PixelRunnerButton({
    required this.label,
    required this.color,
    required this.onTap,
  });
  @override
  State<_PixelRunnerButton> createState() => _PixelRunnerButtonState();
}

class _PixelRunnerButtonState extends State<_PixelRunnerButton>
    with TickerProviderStateMixin {
  late AnimationController _runController;
  late AnimationController _scaleController;
  late Animation<double> _scale;
  @override
  void initState() {
    super.initState();
    _runController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.95).animate(_scaleController);
  }

  @override
  void dispose() {
    _runController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _scaleController.forward(),
      onTapUp: (_) {
        _scaleController.reverse();
        widget.onTap();
      },
      onTapCancel: () => _scaleController.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          height: 90,
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: widget.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: widget.color.withOpacity(0.3)),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedBuilder(
                animation: _runController,
                builder: (context, child) {
                  return Align(
                    alignment: Alignment(
                      _runController.value * 2.5 - 1.25,
                      -0.3,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.directions_run,
                          size: 20,
                          color: widget.color.withOpacity(0.6),
                        ),
                        Icon(
                          Icons.directions_run,
                          size: 20,
                          color: widget.color.withOpacity(0.9),
                        ),
                      ],
                    ),
                  );
                },
              ),
              Positioned(
                bottom: 12,
                child: Text(
                  widget.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
