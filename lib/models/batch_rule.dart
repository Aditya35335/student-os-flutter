class BatchRule {
  final String label; // e.g. Batch A
  final int rollStart;
  final int rollEnd;

  BatchRule({
    required this.label,
    required this.rollStart,
    required this.rollEnd,
  });

  bool appliesTo(int rollNo) {
    return rollNo >= rollStart && rollNo <= rollEnd;
  }
}
