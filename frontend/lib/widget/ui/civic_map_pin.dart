import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';

/// Compact teardrop civic map pin matching the reference web prototype:
/// 45-degree circular teardrop silhouette, uniform white outer border,
/// subtle drop shadow, solid category color, and centered white icon.
class CivicMapPin extends StatelessWidget {
  /// Background fill color of the teardrop marker.
  final Color color;

  /// Category icon rendered in white inside the upper circular lobe.
  final IconData icon;

  /// Whether this marker is currently selected on the map.
  final bool isSelected;

  /// Base logical width before [flutter_screenutil] `.r` scaling.
  final double width;

  /// Base logical height before [flutter_screenutil] `.r` scaling.
  final double height;

  /// Creates a [CivicMapPin].
  const CivicMapPin({
    super.key,
    required this.color,
    required this.icon,
    this.isSelected = false,
    this.width = 32,
    this.height = 38,
  });

  @override
  Widget build(BuildContext context) {
    final pinWidth = width.r;
    final pinHeight = height.r;
    final sidePad = pinWidth * 0.11;
    final topPad = pinWidth * 0.08;
    final diameter = pinWidth - sidePad * 2;
    final iconSize = diameter * 0.54;

    return Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedScale(
        scale: isSelected ? 1.16 : 1.0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          width: pinWidth,
          height: pinHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _TeardropPinPainter(
                    color: color,
                    isSelected: isSelected,
                  ),
                ),
              ),
              Positioned(
                left: sidePad,
                top: topPad,
                width: diameter,
                height: diameter,
                child: Center(
                  child: Icon(icon, size: iconSize, color: ResColors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeardropPinPainter extends CustomPainter {
  final Color color;
  final bool isSelected;

  const _TeardropPinPainter({required this.color, required this.isSelected});

  @override
  void paint(Canvas canvas, Size size) {
    final sidePad = size.width * 0.11;
    final topPad = size.width * 0.08;

    final r = (size.width - sidePad * 2) / 2;
    final cx = size.width / 2;
    final cy = topPad + r;

    // Exact rotated-teardrop geometry (`border-radius: 50% 50% 50% 0` rotated
    // -45 deg): upper circle tangents meet smoothly at +/-45 deg below the
    // equator and converge into a gently rounded bottom point.
    const theta = math.pi / 4;
    final tangentX = r * math.cos(theta);
    final tangentY = r * math.sin(theta);
    final pLeft = Offset(cx - tangentX, cy + tangentY);
    final pRight = Offset(cx + tangentX, cy + tangentY);
    final apexY = cy + r * math.sqrt2;
    final tipInset = r * 0.16;

    final path = Path()
      ..moveTo(pLeft.dx, pLeft.dy)
      ..arcTo(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        math.pi - theta,
        math.pi + 2 * theta,
        false,
      )
      ..lineTo(cx + tipInset, apexY - tipInset)
      ..quadraticBezierTo(cx, apexY, cx - tipInset, apexY - tipInset)
      ..lineTo(pLeft.dx, pLeft.dy)
      ..close();

    final borderWidth = size.width * 0.13;

    // Soft elevation shadow beneath the white-bordered pin.
    final shadowPath = path.shift(const Offset(0, 1.5));
    final shadowPaint = Paint()
      ..color = (isSelected ? color : const Color(0xFF0F172A)).withValues(
        alpha: isSelected ? 0.30 : 0.20,
      )
      ..maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        isSelected ? 3.2 : 2.2,
      );
    canvas.drawPath(
      shadowPath,
      shadowPaint..style = PaintingStyle.fill,
    );

    // Crisp white outer stroke around the full teardrop silhouette.
    canvas.drawPath(
      path,
      Paint()
        ..color = ResColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    // Solid category fill on top so the inner border edge stays crisp.
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(_TeardropPinPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.isSelected != isSelected;
}
