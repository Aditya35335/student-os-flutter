import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

class GuideService {
  // 🔥 THEME COLORS
  static const Color _cyan = Color(0xFF4CC9F0);
  static const TextStyle _titleStyle = TextStyle(
    color: Colors.white,
    fontWeight: FontWeight.bold,
    fontSize: 20,
  );
  static const TextStyle _bodyStyle = TextStyle(
    color: Colors.white70,
    fontSize: 14,
  );

  /// 🔹 HOME SCREEN GUIDE
  static Future<void> showHomeGuide(
    BuildContext context, {
    required String uid,
    required GlobalKey scannerKey,
    required GlobalKey profileKey,
    required GlobalKey logKey,
    required GlobalKey escapeKey,
    required GlobalKey arsenalKey,
    required GlobalKey squadKey,
    required GlobalKey tabsKey,
    required GlobalKey listKey, // 🔥 NEW: Targets the Mission List
  }) async {
    // 1. Check if THIS user has seen it
    final prefs = await SharedPreferences.getInstance();
    bool seen = prefs.getBool('guide_home_$uid') ?? false;
    if (seen) return;

    // 2. Define Targets
    List<TargetFocus> targets = [
      // 1. SCANNER
      _buildTarget(
        scannerKey,
        "VISUAL UPLINK",
        "Tap here to open the Scanner.\nRecruit agents via QR codes.",
        ContentAlign.bottom,
      ),
      // 2. PROFILE (Updated for Presentation Tracker)
      _buildTarget(
        profileKey,
        "COMMAND MENU",
        "Open this menu to access the PRESENTATION TRACKER, Settings, and Field Manual.",
        ContentAlign.bottom,
      ),
      // 3. LOG INTEL
      _buildTarget(
        logKey,
        "MISSION LOGGER",
        "Log new assignments here.\nSet deadlines and track progress.",
        ContentAlign.top,
      ),
      // 4. ESCAPE
      _buildTarget(
        escapeKey,
        "TIME PROTOCOL",
        "View your full academic timetable.",
        ContentAlign.top,
      ),
      // 5. ARSENAL
      _buildTarget(
        arsenalKey,
        "ARSENAL",
        "Manage your subjects and syllabus.",
        ContentAlign.top,
      ),
      // 6. SQUAD
      _buildTarget(
        squadKey,
        "SQUAD NETWORK",
        "Secure chat and intel sharing.",
        ContentAlign.top,
      ),
      // 7. TABS
      _buildTarget(
        tabsKey,
        "ARCHIVES",
        "Switch tabs to view Active vs. Completed missions.",
        ContentAlign.top,
      ),
      // 8. LIST AREA (Gestures Guide)
      _buildTarget(
        listKey,
        "TACTICAL GESTURES",
        "Your missions appear here.\n\n⬅️ SWIPE LEFT to DELETE.\n➡️ SWIPE RIGHT to COMPLETE.\n\n(To RESTORE a completed mission, go to the Log tab and swipe Right again!)",
        ContentAlign.top,
      ),
    ];

    // 3. Show Tutorial
    TutorialCoachMark(
      targets: targets,
      colorShadow: const Color(0xFF0F2027),
      paddingFocus: 10,
      opacityShadow: 0.9,

      // SKIP BUTTON
      skipWidget: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.redAccent.withOpacity(0.2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.redAccent),
        ),
        child: const Text(
          "SKIP BRIEFING",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      alignSkip: Alignment.bottomRight,

      onFinish: () => prefs.setBool('guide_home_$uid', true),
      onSkip: () {
        prefs.setBool('guide_home_$uid', true);
        return true;
      },
    ).show(context: context);
  }

  // 🔥 HELPER TO BUILD TARGETS
  static TargetFocus _buildTarget(
    GlobalKey key,
    String title,
    String body,
    ContentAlign align,
  ) {
    return TargetFocus(
      identify: title,
      keyTarget: key,
      enableOverlayTab: true,
      contents: [
        TargetContent(
          align: align,
          builder: (context, controller) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _titleStyle),
                const SizedBox(height: 10),
                Text(body, style: _bodyStyle),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () => controller.next(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _cyan.withOpacity(0.2),
                      border: Border.all(color: _cyan),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "TAP TO CONTINUE",
                          style: TextStyle(
                            color: _cyan,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 5),
                        Icon(Icons.arrow_forward, color: _cyan, size: 14),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
      shape: ShapeLightFocus.RRect,
      radius: 15,
    );
  }
}
