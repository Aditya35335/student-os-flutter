import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final _notifications = FlutterLocalNotificationsPlugin();
  static final Random _random = Random();

  // --- COOL AGENT GREETINGS ---
  static final List<String> _greetings = [
    "Morning, Agent. Systems Online. 🕶️",
    "Rise and Grind. The mission awaits. ☕",
    "Protocol Initiated: Seize the Day. 🚀",
    "Intel Received: It's Go Time. 📂",
    "Warning: High Productivity Levels Detected. ⚡",
  ];

  static final List<String> _debriefMessages = [
    "Mission Cycle Complete. Report status. 📝",
    "The day is done. Log your intel. 📂",
    "Debriefing Required. What did we accomplish? 🕵️",
    "College Protocol Ended. Update Mission Board. 🚀",
  ];

  static String _getRandomGreeting() =>
      _greetings[_random.nextInt(_greetings.length)];
  static String _getRandomDebrief() =>
      _debriefMessages[_random.nextInt(_debriefMessages.length)];

  // ---------------- INIT ----------------
  static Future<void> init() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.local);

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings();

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(settings);

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();

    await _createChannels(androidPlugin);
  }

  // --------- CHANNEL CREATION ----------
  static Future<void> _createChannels(
    AndroidFlutterLocalNotificationsPlugin? plugin,
  ) async {
    if (plugin == null) return;

    const channels = [
      AndroidNotificationChannel(
        'debrief_channel',
        'Daily Debrief',
        importance: Importance.max,
      ),
      AndroidNotificationChannel(
        'morning_ch_final',
        'Morning Briefing',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'warning_ch_final',
        'Escape Warning',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'escape_channel_final_v2',
        'Escape Alarm',
        importance: Importance.max,
      ),
      AndroidNotificationChannel(
        'submission_ch_final',
        'Submission Alerts',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'presentation_ch_final',
        'Presentation Alerts',
        importance: Importance.high,
      ),
      // 🔥 NEW CHANNEL FOR PRINTS
      AndroidNotificationChannel(
        'print_ch_final',
        'Print Reminders',
        importance: Importance.high,
      ),
    ];

    for (final c in channels) {
      await plugin.createNotificationChannel(c);
    }
  }

  // --- CHECK PENDING ---
  static Future<List<PendingNotificationRequest>>
  checkPendingNotifications() async {
    return await _notifications.pendingNotificationRequests();
  }

  // --- WEEKLY DEBRIEF ---
  static Future<void> scheduleWeeklyDebrief(
    int id,
    int dayOfWeek,
    int hour,
    int minute,
  ) async {
    await _notifications.zonedSchedule(
      id,
      "🏁 DEBRIEFING PROTOCOL",
      _getRandomDebrief(),
      _nextInstanceOfDayAndTime(dayOfWeek, hour, minute),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'debrief_channel',
          'Daily Debrief',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // --- MORNING BRIEFING ---
  static Future<void> scheduleMorningBriefing(
    int id,
    int hour,
    int minute,
  ) async {
    final target = _getNextTime(
      hour,
      minute,
    ).subtract(const Duration(hours: 1));
    await _scheduleRelative(
      id,
      "🌅 BRIEFING INCOMING",
      _getRandomGreeting(),
      target,
      'morning_ch_final',
      Colors.blueAccent,
    );
  }

  // --- ESCAPE WARNING ---
  static Future<void> scheduleEscapeWarning(
    int id,
    int hour,
    int minute,
  ) async {
    final target = _getNextTime(
      hour,
      minute,
    ).subtract(const Duration(minutes: 5));
    await _scheduleRelative(
      id,
      "⏳ EXFILTRATION IMMINENT",
      "5 minutes to extraction. Pack your gear.",
      target,
      'warning_ch_final',
      Colors.orangeAccent,
    );
  }

  // --- ESCAPE ALARM ---
  static Future<void> scheduleEscapeAlarm(int id, int hour, int minute) async {
    final targetDate = _getNextTime(hour, minute);
    if (targetDate.isBefore(DateTime.now())) return;

    final Int64List vibrationPattern = Int64List.fromList([
      0,
      5000,
      1000,
      5000,
    ]);

    await _notifications.zonedSchedule(
      id,
      "🏃💨 MISSION ACCOMPLISHED",
      "Sector Clear. Escape protocol active. Go!",
      _toTZ(targetDate),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'escape_channel_final_v2',
          'Escape Protocols',
          importance: Importance.max,
          priority: Priority.max,
          enableVibration: true,
          vibrationPattern: vibrationPattern,
          fullScreenIntent: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // --- SUBMISSION REMINDERS ---
  static Future<void> scheduleSubmissionReminders(
    int baseId,
    String subject,
    String type,
    DateTime dueDate,
  ) async {
    final dayBefore = dueDate.subtract(const Duration(days: 1));
    final times = [9, 16, 21];

    for (int i = 0; i < times.length; i++) {
      final reminderTime = DateTime(
        dayBefore.year,
        dayBefore.month,
        dayBefore.day,
        times[i],
      );
      if (reminderTime.isBefore(DateTime.now())) continue;

      await _scheduleRelative(
        baseId + i,
        "⚠️ DEADLINE: $subject",
        "$type submission due tomorrow.",
        reminderTime,
        'submission_ch_final',
        const Color(0xFFF72585),
      );
    }
  }

  // 🔥 --- PRINT REMINDER (24 Hours Before) ---
  static Future<void> schedulePrintReminder(
    int id,
    String subject,
    DateTime dueDate,
  ) async {
    // Exact 24 hours before
    final reminderTime = dueDate.subtract(const Duration(hours: 24));

    // Check if time has already passed
    if (reminderTime.isBefore(DateTime.now())) return;

    await _scheduleRelative(
      id,
      "🖨️ PRINT OPERATION: $subject",
      "Get your prints ready now. Don't rush tomorrow morning.",
      reminderTime,
      'print_ch_final', // New Channel
      Colors.tealAccent,
    );
  }

  // --- PRESENTATION ---
  static Future<void> schedulePresentation(
    int id,
    String topic,
    String subject,
    DateTime date,
  ) async {
    final alertTime = date.subtract(const Duration(days: 1)).copyWith(hour: 20);
    if (alertTime.isBefore(DateTime.now())) return;

    await _scheduleRelative(
      id,
      "🎤 STAGE BRIEFING: $subject",
      "Topic: '$topic'. Review your notes, Agent.",
      alertTime,
      'presentation_ch_final',
      Colors.purpleAccent,
    );
  }

  // ---------------- HELPERS ----------------
  static Future<void> _scheduleRelative(
    int id,
    String title,
    String body,
    DateTime target,
    String channel,
    Color color,
  ) async {
    if (target.isBefore(DateTime.now())) return;

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      _toTZ(target),
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel,
          'Alerts',
          importance: Importance.max,
          priority: Priority.high,
          color: color,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static DateTime _getNextTime(int hour, int minute) {
    final now = DateTime.now();
    final scheduled = DateTime(now.year, now.month, now.day, hour, minute);
    return scheduled.isBefore(now)
        ? scheduled.add(const Duration(days: 1))
        : scheduled;
  }

  static tz.TZDateTime _nextInstanceOfDayAndTime(
    int dayOfWeek,
    int hour,
    int minute,
  ) {
    tz.TZDateTime date = _toTZ(_getNextTime(hour, minute));
    while (date.weekday != dayOfWeek) {
      date = date.add(const Duration(days: 1));
    }
    return date;
  }

  static tz.TZDateTime _toTZ(DateTime date) =>
      tz.TZDateTime.from(date, tz.local);

  static Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }
}
