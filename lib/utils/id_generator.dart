import 'dart:math';

class IdGenerator {
  static String generate10DigitId() {
    final random = Random();
    return List.generate(10, (_) => random.nextInt(10)).join();
  }
}
