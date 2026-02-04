class TimetableEntry {
  final String id;
  final String day; // Monday, Tuesday, etc.
  String subject;
  String room;
  DateTime startTime;
  DateTime endTime;

  /// e.g. "Batch A", "Batch B", "Roll 1-60"
  final String batchLabel;

  /// After roll filtering
  bool isActive;

  TimetableEntry({
    required this.id,
    required this.day,
    required this.subject,
    required this.room,
    required this.startTime,
    required this.endTime,
    required this.batchLabel,
    this.isActive = true,
  });
}
