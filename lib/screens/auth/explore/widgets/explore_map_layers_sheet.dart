import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/widget/view/common_button.dart';

/// Opens the OpenFreeMap layers configuration bottom sheet (`Standard`,
/// `Simple`, `Night`, label toggle, and 500 m alert radius toggle).
Future<({ExploreMapLayerStyle style, bool showLabels, bool showAlertRadius})?>
showExploreMapLayersSheet({
  required BuildContext context,
  required ExploreMapLayerStyle initialStyle,
  required bool initialShowLabels,
  required bool initialShowAlertRadius,
}) {
  return showModalBottomSheet<
    ({ExploreMapLayerStyle style, bool showLabels, bool showAlertRadius})
  >(
    context: context,
    isScrollControlled: true,
    backgroundColor: ResColors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(ResFonts.radiusDialog.r),
      ),
    ),
    builder: (_) => _ExploreMapLayersSheet(
      initialStyle: initialStyle,
      initialShowLabels: initialShowLabels,
      initialShowAlertRadius: initialShowAlertRadius,
    ),
  );
}

class _ExploreMapLayersSheet extends StatefulWidget {
  final ExploreMapLayerStyle initialStyle;
  final bool initialShowLabels;
  final bool initialShowAlertRadius;

  const _ExploreMapLayersSheet({
    required this.initialStyle,
    required this.initialShowLabels,
    required this.initialShowAlertRadius,
  });

  @override
  State<_ExploreMapLayersSheet> createState() => _ExploreMapLayersSheetState();
}

class _ExploreMapLayersSheetState extends State<_ExploreMapLayersSheet> {
  late ExploreMapLayerStyle _selectedStyle;
  late bool _showLabels;
  late bool _showAlertRadius;

  @override
  void initState() {
    super.initState();
    _selectedStyle = widget.initialStyle;
    _showLabels = widget.initialShowLabels;
    _showAlertRadius = widget.initialShowAlertRadius;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 22.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Map layers',
                    style: ResTextStyles.h2.copyWith(fontSize: 19.sp),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, size: 22.r, color: ResColors.slate),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Row(
              children: ExploreMapLayerStyle.values
                  .map(
                    (style) => Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4.w),
                        child: _buildStylePreviewTile(style),
                      ),
                    ),
                  )
                  .toList(),
            ),
            SizedBox(height: 16.h),
            _buildSwitchRow(
              title: 'Map labels',
              subtitle: 'Roads, places and landmarks',
              value: _showLabels,
              onChanged: (v) => setState(() => _showLabels = v),
            ),
            Divider(height: 20.h, color: ResColors.line),
            _buildSwitchRow(
              title: 'Alert radius',
              subtitle: '500 m around your active points',
              value: _showAlertRadius,
              onChanged: (v) => setState(() => _showAlertRadius = v),
            ),
            SizedBox(height: 20.h),
            CommonButton(
              label: 'Done',
              onPressed: () => Navigator.of(context).pop((
                style: _selectedStyle,
                showLabels: _showLabels,
                showAlertRadius: _showAlertRadius,
              )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStylePreviewTile(ExploreMapLayerStyle style) {
    final isSelected = _selectedStyle == style;
    final palette = switch (style) {
      ExploreMapLayerStyle.standard => (
        bg: const Color(0xFFEDF1F4),
        road: ResColors.white,
        park: const Color(0xFFBBE7C2),
        water: const Color(0xFF8CD0F7),
      ),
      ExploreMapLayerStyle.simple => (
        bg: const Color(0xFFF3F5F7),
        road: ResColors.white,
        park: const Color(0xFFDDE3DE),
        water: const Color(0xFFCDD8DF),
      ),
      ExploreMapLayerStyle.night => (
        bg: const Color(0xFF282F36),
        road: const Color(0xFF3E4854),
        park: const Color(0xFF354A3E),
        water: const Color(0xFF275266),
      ),
    };

    return InkWell(
      onTap: () => setState(() => _selectedStyle = style),
      borderRadius: BorderRadius.circular(14.r),
      child: Column(
        children: [
          Container(
            height: 62.h,
            decoration: BoxDecoration(
              color: palette.bg,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: isSelected ? ResColors.primary : ResColors.inputBorder,
                width: isSelected ? 2 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: CustomPaint(
              size: const Size(double.infinity, double.infinity),
              painter: _MiniMapSwatchPainter(
                road: palette.road,
                park: palette.park,
                water: palette.water,
              ),
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            style.label,
            style: ResTextStyles.caption.copyWith(
              fontSize: 12.5.sp,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? ResColors.primary : ResColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: ResTextStyles.fieldLabel.copyWith(fontSize: 14.5.sp),
              ),
              SizedBox(height: 2.h),
              Text(
                subtitle,
                style: ResTextStyles.caption.copyWith(fontSize: 12.sp),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          activeTrackColor: ResColors.primary,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _MiniMapSwatchPainter extends CustomPainter {
  final Color road;
  final Color park;
  final Color water;

  const _MiniMapSwatchPainter({
    required this.road,
    required this.park,
    required this.water,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final parkPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.42, 0)
      ..lineTo(size.width * 0.24, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(parkPath, Paint()..color = park);

    final waterPath = Path()
      ..moveTo(size.width * 0.56, size.height)
      ..lineTo(size.width, size.height * 0.22)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(waterPath, Paint()..color = water);

    canvas.drawLine(
      Offset(size.width * 0.34, 0),
      Offset(size.width * 0.72, size.height),
      Paint()
        ..color = road
        ..strokeWidth = 7,
    );
  }

  @override
  bool shouldRepaint(_MiniMapSwatchPainter oldDelegate) =>
      oldDelegate.road != road ||
      oldDelegate.park != park ||
      oldDelegate.water != water;
}
