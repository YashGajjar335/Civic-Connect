import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/widget/ui/civic_brand_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Responsive shell shared by authentication screens (Login and Sign Up).
///
/// Renders [child] full-width on narrow screens and inside a `430px` white
/// side rail beside the city backdrop on desktop/tablet viewports.
class AuthSplitLayout extends StatelessWidget {
  /// Primary form content rendered inside the auth rail.
  final Widget child;

  /// Creates an [AuthSplitLayout].
  const AuthSplitLayout({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= AppConstants.desktopBreakpoint;
          if (!isWide) {
            return child;
          }

          return Row(
            children: [
              Container(
                width: AppConstants.railMaxWidth,
                decoration: const BoxDecoration(
                  color: ResColors.white,
                  border: Border(right: BorderSide(color: ResColors.line)),
                ),
                child: child,
              ),
              Expanded(child: _buildCityBackdrop()),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCityBackdrop() {
    return ColoredBox(
      color: ResColors.canvasBg,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(32.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CivicBrandLogo(emblemSize: 56, showWordmark: false),
              SizedBox(height: 16.h),
              Text(
                '${AppConstants.appName} · ${AppConstants.defaultCity}',
                style: ResTextStyles.h2.copyWith(fontSize: 19.sp),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8.h),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 340.r),
                child: Text(
                  'Track local civic issues, neighborhood reports, and saved places.',
                  style: ResTextStyles.subtitle.copyWith(fontSize: 14.sp),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
