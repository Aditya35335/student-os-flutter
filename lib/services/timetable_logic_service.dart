import '../models/timetable_entry.dart';
import '../models/break_entry.dart';
import '../models/batch_rule.dart';

class TimetableLogicService {
  /// Apply roll number filtering
  static List<TimetableEntry> filterByRollNumber({
    required int rollNo,
    required List<TimetableEntry> entries,
    required List<BatchRule> batchRules,
  }) {
    for (final entry in entries) {
      final rule = batchRules.firstWhere(
        (r) => r.label == entry.batchLabel,
        orElse: () =>
            BatchRule(label: entry.batchLabel, rollStart: 0, rollEnd: 9999),
      );

      entry.isActive = rule.appliesTo(rollNo);
    }

    return entries.where((e) => e.isActive).toList();
  }

  /// Get next upcoming class
  static TimetableEntry? getNextClass(
    List<TimetableEntry> entries,
    List<BreakEntry> breaks,
  ) {
    final now = DateTime.now();

    final upcoming = entries
        .where((e) => e.isActive && e.startTime.isAfter(now))
        .toList();

    if (upcoming.isEmpty) return null;

    upcoming.sort((a, b) => a.startTime.compareTo(b.startTime));

    return upcoming.first;
  }

  /// Check if current time is a break
  static BreakEntry? getCurrentBreak(List<BreakEntry> breaks) {
    final now = DateTime.now();

    for (final b in breaks) {
      if (now.isAfter(b.startTime) && now.isBefore(b.endTime)) {
        return b;
      }
    }
    return null;
  }
}
