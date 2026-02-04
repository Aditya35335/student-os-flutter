import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/ocr_service.dart';

class OcrHighlightPainter extends CustomPainter {
  final List<OcrLine> lines;
  final double scale;

  OcrHighlightPainter({
    required this.lines,
    required this.scale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.cyanAccent.withOpacity(0.8);

    for (final line in lines) {
      final rect = Rect.fromLTRB(
        line.boundingBox.left * scale,
        line.boundingBox.top * scale,
        line.boundingBox.right * scale,
        line.boundingBox.bottom * scale,
      );

      canvas.drawRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
