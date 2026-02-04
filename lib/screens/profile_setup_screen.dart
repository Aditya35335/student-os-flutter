import 'dart:math';
import 'dart:io'; // 🔥 Required for File
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart'; // 🔥 Required package
import 'home_screen.dart';

class ProfileSetupScreen extends StatefulWidget {
  final bool edit;
  const ProfileSetupScreen({super.key, this.edit = false});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final college = TextEditingController();
  final branch = TextEditingController();
  final roll = TextEditingController();
  final division = TextEditingController();

  String year = "1st Year";
  String semester = "Sem 1";
  String avatar = "anime1";
  String avatarType = "asset"; // 🔥 Tracks if image is 'asset' or 'local'
  String email = "";
  String appUserId = "";
  bool _isLoading = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      name.text = prefs.getString("fullName") ?? "";
      phone.text = prefs.getString("phone") ?? "";
      college.text = prefs.getString("college") ?? "";
      branch.text = prefs.getString("branch") ?? "";
      roll.text = prefs.getString("roll") ?? "";
      division.text = prefs.getString("division") ?? "";

      year = prefs.getString("year") ?? year;
      semester = prefs.getString("semester") ?? semester;
      avatar = prefs.getString("avatar") ?? avatar;
      avatarType = prefs.getString("avatarType") ?? "asset"; // Load type
      appUserId = prefs.getString("appUserId") ?? "";

      email = FirebaseAuth.instance.currentUser?.email ?? "";
    });

    // Fallback to Firestore if local storage is empty
    if (name.text.isEmpty) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        final doc = await FirebaseFirestore.instance
            .collection("users")
            .doc(uid)
            .get();
        if (doc.exists) {
          final data = doc.data()!;
          setState(() {
            name.text = data['fullName'] ?? "";
            phone.text = data['phone'] ?? "";
            college.text = data['college'] ?? "";
            branch.text = data['branch'] ?? "";
            division.text = data['division'] ?? "";
            roll.text = data['roll'] ?? "";
            year = data['year'] ?? year;
            semester = data['semester'] ?? semester;
            avatar = data['avatar'] ?? avatar;
            avatarType = data['avatarType'] ?? "asset";
            appUserId = data['appUserId'] ?? "";
          });
        }
      }
    }
  }

  String _generate10DigitId() {
    final random = Random();
    return (1000000000 + random.nextInt(900000000)).toString();
  }

  // 🔥 IMAGE PICKER LOGIC
  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          avatar = image.path;
          avatarType = "local";
        });
      }
    } catch (e) {
      _alert("Could not access gallery.");
    }
  }

  Future<void> _save() async {
    if (name.text.trim().isEmpty ||
        phone.text.trim().isEmpty ||
        college.text.trim().isEmpty ||
        branch.text.trim().isEmpty ||
        division.text.trim().isEmpty) {
      _alert("Please fill all required fields");
      return;
    }

    String cleanPhone = phone.text.trim();
    if (cleanPhone.length != 10 || int.tryParse(cleanPhone) == null) {
      _alert("Invalid Phone Number.\nPlease enter exactly 10 digits.");
      return;
    }

    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (appUserId.isEmpty) {
      appUserId = _generate10DigitId();
    }

    final userData = {
      "uid": user.uid,
      "appUserId": appUserId,
      "fullName": name.text.trim(),
      "phone": cleanPhone,
      "college": college.text.trim(),
      "branch": branch.text.trim(),
      "division": division.text.trim(),
      "roll": roll.text.trim(),
      "year": year,
      "semester": semester,
      "email": email,
      "avatar": avatar,
      "avatarType": avatarType, // 🔥 Save Type
      "profileCompleted": true,
      "lastUpdated": FieldValue.serverTimestamp(),
    };

    try {
      await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .set(userData, SetOptions(merge: true));

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString("uid", user.uid);
      await prefs.setString("appUserId", appUserId);
      await prefs.setString("fullName", userData["fullName"] as String);
      await prefs.setString("phone", userData["phone"] as String);
      await prefs.setString("college", userData["college"] as String);
      await prefs.setString("branch", userData["branch"] as String);
      await prefs.setString("division", userData["division"] as String);
      await prefs.setString("roll", userData["roll"] as String);
      await prefs.setString("year", userData["year"] as String);
      await prefs.setString("semester", userData["semester"] as String);
      await prefs.setString("email", userData["email"] as String);
      await prefs.setString("avatar", userData["avatar"] as String);
      await prefs.setString(
        "avatarType",
        userData["avatarType"] as String,
      ); // 🔥 Save Type
      await prefs.setBool("profileCompleted", true);

      if (!mounted) return;

      if (widget.edit) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Profile Updated! ✅")));
        Navigator.pop(context);
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (_) => false,
        );
      }
    } catch (e) {
      _alert("Failed to save profile.\nError: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _alert(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("⚠️", style: TextStyle(color: Colors.white)),
        content: Text(msg, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK", style: TextStyle(color: Colors.blueAccent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: widget.edit
          ? AppBar(
              title: const Text("Edit Details"),
              backgroundColor: Colors.transparent,
              elevation: 0,
            )
          : null,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      widget.edit
                          ? "Update Identity ✏️"
                          : "Academic Profile 🎓",
                      style: const TextStyle(
                        fontSize: 28,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _avatarPicker(),
                    const SizedBox(height: 20),
                    _field(name, "Full Name *"),
                    _field(phone, "Phone Number (10 digits) *", isNumber: true),
                    _field(college, "College Name *"),
                    Row(
                      children: [
                        Expanded(child: _field(branch, "Branch *")),
                        const SizedBox(width: 10),
                        SizedBox(width: 100, child: _field(division, "Div *")),
                      ],
                    ),
                    _dropdown("Year", year, [
                      "1st Year",
                      "2nd Year",
                      "3rd Year",
                      "4th Year",
                    ], (v) => setState(() => year = v)),
                    _dropdown("Semester", semester, [
                      "Sem 1",
                      "Sem 2",
                      "Sem 3",
                      "Sem 4",
                      "Sem 5",
                      "Sem 6",
                      "Sem 7",
                      "Sem 8",
                    ], (v) => setState(() => semester = v)),
                    _field(roll, "Roll No (Optional)"),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _save,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                        backgroundColor: Colors.blueAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: Text(
                        widget.edit ? "Update Identity" : "Save & Continue",
                        style: const TextStyle(
                          color: Colors.white,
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

  Widget _avatarPicker() {
    return SizedBox(
      height: 110,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          // 🔥 1. CUSTOM UPLOAD BUTTON
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              width: 84, // Same as radius * 2
              decoration: BoxDecoration(
                border: Border.all(
                  color: avatarType == 'local'
                      ? Colors.blueAccent
                      : Colors.white24,
                  width: 3,
                ),
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.1),
              ),
              child: avatarType == 'local'
                  ? ClipOval(child: Image.file(File(avatar), fit: BoxFit.cover))
                  : const Icon(Icons.add_a_photo, color: Colors.white70),
            ),
          ),

          // 🔥 2. ANIME ASSETS
          ...List.generate(10, (i) {
            final a = "anime${i + 1}";
            final isSelected = (avatar == a && avatarType == 'asset');
            return GestureDetector(
              onTap: () => setState(() {
                avatar = a;
                avatarType = "asset"; // Switch back to asset mode
              }),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: isSelected ? Colors.blueAccent : Colors.white24,
                    width: 3,
                  ),
                  shape: BoxShape.circle,
                ),
                child: CircleAvatar(
                  radius: 42,
                  backgroundImage: AssetImage("assets/avatars/$a.png"),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String h, {bool isNumber = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        maxLength: isNumber ? 10 : null,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          counterText: "",
          hintText: h,
          hintStyle: const TextStyle(color: Colors.white70),
          filled: true,
          fillColor: Colors.white.withOpacity(0.1),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _dropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: value,
        dropdownColor: const Color(0xFF1E1E1E),
        items: items
            .map(
              (e) => DropdownMenuItem(
                value: e,
                child: Text(e, style: const TextStyle(color: Colors.white)),
              ),
            )
            .toList(),
        onChanged: (v) => onChanged(v!),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          filled: true,
          fillColor: Colors.white.withOpacity(0.1),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
