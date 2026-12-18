import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_text_styles.dart';

/// Reusable Civic Connect pin mark and wordmark matching the web prototype.
class CivicBrandLogo extends StatelessWidget {
  /// Height of the pin emblem; width scales proportionally.
  final double emblemSize;

  /// Font size of the `CivicConnect` wordmark.
  final double fontSize;

  /// Whether to show the `CivicConnect` wordmark beside the emblem.
  final bool showWordmark;

  /// Creates a [CivicBrandLogo].
  const CivicBrandLogo({
    super.key,
    this.emblemSize = 36,
    this.fontSize = 22,
    this.showWordmark = true,
  });

  @override
  Widget build(BuildContext context) {
    final scaledEmblemHeight = emblemSize.h;
    final scaledFontSize = fontSize.sp;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: Size(scaledEmblemHeight * (38 / 44), scaledEmblemHeight),
          painter: const _CivicPinPainter(),
        ),
        if (showWordmark) ...[
          SizedBox(width: 8.w),
          Text.rich(
            TextSpan(
              text: 'Civic',
              style: ResTextStyles.brand.copyWith(fontSize: scaledFontSize),
              children: [
                TextSpan(
                  text: 'Connect',
                  style: ResTextStyles.brand.copyWith(
                    fontSize: scaledFontSize,
                    color: ResColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CivicPinPainter extends CustomPainter {
  const _CivicPinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 38.0;
    final sy = size.height / 44.0;
    canvas.save();
    canvas.scale(sx, sy);

    // Outer pin silhouette (#1769ED)
    final pinPath = Path()
      ..moveTo(19, 43)
      ..cubicTo(15, 38, 2, 26, 2, 18)
      ..arcToPoint(
        const Offset(36, 18),
        radius: const Radius.circular(17),
        clockwise: true,
      )
      ..cubicTo(36, 26, 23, 38, 19, 43)
      ..close();
    canvas.drawPath(pinPath, Paint()..color = ResColors.brandPinBlue);

    // Lower-left teal ribbon accent (#11B9A5)
    final tealPath = Path()
      ..moveTo(2, 18)
      ..cubicTo(2, 24, 8, 31, 11, 34)
      ..lineTo(27, 16)
      ..lineTo(18, 8)
      ..close();
    canvas.save();
    canvas.clipPath(pinPath);
    canvas.drawPath(tealPath, Paint()..color = ResColors.brandTeal);
    canvas.restore();

    // Inner white disc
    canvas.drawCircle(
      const Offset(19, 17.5),
      10.8,
      Paint()..color = ResColors.white,
    );

    // Inner blue 'C' stroke
    final cPaint = Paint()
      ..color = ResColors.brandPinBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.9
      ..strokeCap = StrokeCap.round;
    final cPath = Path()
      ..moveTo(23, 13)
      ..arcToPoint(
        const Offset(23, 22),
        radius: const Radius.circular(6.1),
        largeArc: true,
        clockwise: false,
      );
    canvas.drawPath(cPath, cPaint);

    // Center-right teal dot
    canvas.drawCircle(
      const Offset(24.5, 17.5),
      1.8,
      Paint()..color = ResColors.brandTeal,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
