import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The Offsave mark: a download arrow landing in an open tray with a chat-style tail.
/// Geometry matches res/drawable/ic_launcher_foreground.xml.
class OffsaveLogo extends StatelessWidget {
  const OffsaveLogo({super.key, this.size = 44});
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Offsave',
    image: true,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: AppColors.green, borderRadius: BorderRadius.circular(size * 0.28)),
      child: CustomPaint(painter: _MarkPainter()),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Crop to the middle of the 108-unit icon canvas, as launchers do.
    canvas.scale(size.width / 76);
    canvas.translate(-16, -18);
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const r = Radius.circular(11);
    canvas.drawPath(
      Path()
        ..moveTo(33, 51)
        ..lineTo(33, 63)
        ..arcToPoint(const Offset(44, 74), radius: r, clockwise: false)
        ..lineTo(57, 74)
        ..lineTo(68, 84)
        ..lineTo(68, 73.6)
        ..arcToPoint(const Offset(75, 63), radius: r, clockwise: false)
        ..lineTo(75, 51),
      stroke,
    );
    canvas.drawPath(
      Path()
        ..moveTo(54, 28)
        ..lineTo(54, 58)
        ..moveTo(42.5, 47)
        ..lineTo(54, 58.5)
        ..lineTo(65.5, 47),
      stroke,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}
