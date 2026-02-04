class BreakEntry {
  final String day;
  final DateTime startTime;
  final DateTime endTime;
  final String label; // Lunch, Tea Break, etc.

  BreakEntry({
    required this.day,
    required this.startTime,
    required this.endTime,
    required this.label,
  });
}
