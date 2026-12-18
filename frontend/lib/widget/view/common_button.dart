import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';

/// Visual styles supported by [CommonButton].
enum CommonButtonVariant {
  /// Solid brand-blue pill button (`.primary` in prototype).
  primary,

  /// Soft light-blue tinted pill button (`.soft` in prototype).
  soft,

  /// Borderless inline link button (`.link` in prototype).
  link,
}

/// Reusable pill/link button matching the Civic Connect design system.
class CommonButton extends StatelessWidget {
  /// Button text label.
  final String label;

  /// Callback invoked on tap; button is disabled when `null` or [isLoading].
  final VoidCallback? onPressed;

  /// Visual variant of the button.
  final CommonButtonVariant variant;

  /// Whether to render a loading spinner instead of the label.
  final bool isLoading;

  /// Whether the button expands to full available width.
  final bool fullWidth;

  /// Optional icon placed before [label].
  final Widget? leadingIcon;

  /// Optional icon placed after [label].
  final Widget? trailingIcon;

  /// Minimum height of the button.
  final double minHeight;

  /// Creates a [CommonButton].
  const CommonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = CommonButtonVariant.primary,
    this.isLoading = false,
    this.fullWidth = true,
    this.leadingIcon,
    this.trailingIcon,
    this.minHeight = 48,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;

    final (backgroundColor, foregroundColor) = switch (variant) {
      CommonButtonVariant.primary => (ResColors.primary, ResColors.white),
      CommonButtonVariant.soft => (ResColors.primarySoft, ResColors.primary),
      CommonButtonVariant.link => (Colors.transparent, ResColors.primary),
    };

    final effectiveMinHeight = minHeight.h;

    final child = isLoading
        ? SizedBox(
            width: 20.w,
            height: 20.h,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
            ),
          )
        : Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leadingIcon != null) ...[leadingIcon!, SizedBox(width: 8.w)],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: ResTextStyles.button.copyWith(
                    fontSize: 14.sp,
                    color: foregroundColor,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                SizedBox(width: 6.w),
                trailingIcon!,
              ],
            ],
          );

    if (variant == CommonButtonVariant.link) {
      return TextButton(
        onPressed: effectiveOnPressed,
        style: TextButton.styleFrom(
          foregroundColor: foregroundColor,
          minimumSize: Size(
            fullWidth ? double.infinity : 0,
            effectiveMinHeight,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ResFonts.radiusPill.r),
          ),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        ),
        child: child,
      );
    }

    return FilledButton(
      onPressed: effectiveOnPressed,
      style: FilledButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        disabledBackgroundColor: backgroundColor.withValues(alpha: 0.55),
        disabledForegroundColor: foregroundColor.withValues(alpha: 0.8),
        elevation: 0,
        minimumSize: Size(fullWidth ? double.infinity : 0, effectiveMinHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ResFonts.radiusPill.r),
        ),
        padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
      ),
      child: child,
    );
  }
}
