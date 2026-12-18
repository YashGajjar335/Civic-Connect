import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/utils/constant.dart';

/// Reusable text input field wrapping [TextFormField] with an optional
/// external [title], uniform input height/padding, password visibility
/// toggling, validation support, and an optional `NOTE:` footer.
class CommonTextField extends StatefulWidget {
  /// Controls the text being edited.
  final TextEditingController? controller;

  /// Controls the focus state of this field.
  final FocusNode? focusNode;

  /// Optional title displayed above the input field.
  final String? title;

  /// Optional label displayed inside the input decoration.
  final String? label;

  /// Optional placeholder text shown when the field is empty.
  final String? hint;

  /// Optional note displayed below the input field prefixed with `NOTE:`.
  final String? note;

  /// Optional widget rendered before the editable area.
  final Widget? prefixIcon;

  /// Optional widget rendered after the editable area.
  ///
  /// When [isPassword] is `true` and [suffixIcon] is `null`, an automatic
  /// visibility toggle button is displayed instead.
  final Widget? suffixIcon;

  /// Whether this field masks input as a password with a visibility toggle.
  final bool isPassword;

  /// Initial obscured state when [isPassword] is `false`.
  final bool obscureText;

  /// Type of keyboard to display for editing.
  final TextInputType? keyboardType;

  /// Action button to display on the soft keyboard.
  final TextInputAction? textInputAction;

  /// Input formatters applied to user input.
  final List<TextInputFormatter>? inputFormatters;

  /// Whether the field prevents editing while remaining focusable.
  final bool readOnly;

  /// Whether the field accepts user interaction.
  final bool enabled;

  /// Form validation callback, typically using [Validator].
  final FormFieldValidator<String>? validator;

  /// Controls when validation runs automatically.
  final AutovalidateMode? autovalidateMode;

  /// Custom [InputDecoration] merged with [label], [hint], and icons.
  final InputDecoration? decoration;

  /// Optional custom padding inside the input field.
  final EdgeInsetsGeometry? contentPadding;

  /// Optional initial value when [controller] is omitted.
  final String? initialValue;

  /// Maximum number of lines for the input.
  final int maxLines;

  /// Minimum number of lines for the input.
  final int? minLines;

  /// Maximum character length allowed.
  final int? maxLength;

  /// Capitalization behavior for text input.
  final TextCapitalization textCapitalization;

  /// Autofill hints for platform password managers and keyboards.
  final Iterable<String>? autofillHints;

  /// Called whenever the field value changes.
  final ValueChanged<String>? onChanged;

  /// Called when the user submits the field from the keyboard.
  final ValueChanged<String>? onFieldSubmitted;

  /// Called when the field is tapped.
  final VoidCallback? onTap;

  /// Creates a [CommonTextField].
  const CommonTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.title,
    this.label,
    this.hint,
    this.note,
    this.prefixIcon,
    this.suffixIcon,
    this.isPassword = false,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.readOnly = false,
    this.enabled = true,
    this.validator,
    this.autovalidateMode,
    this.decoration,
    this.contentPadding,
    this.initialValue,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.onChanged,
    this.onFieldSubmitted,
    this.onTap,
  });

  @override
  State<CommonTextField> createState() => _CommonTextFieldState();
}

class _CommonTextFieldState extends State<CommonTextField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword || widget.obscureText;
  }

  @override
  void didUpdateWidget(covariant CommonTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPassword != widget.isPassword ||
        oldWidget.obscureText != widget.obscureText) {
      _obscureText = widget.isPassword || widget.obscureText;
    }
  }

  void _toggleVisibility() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isWide =
        MediaQuery.sizeOf(context).width >= AppConstants.desktopBreakpoint;
    final horizontalInset = isWide ? 14.r : 14.w;
    final effectiveSuffix =
        widget.suffixIcon ??
        (widget.isPassword
            ? IconButton(
                onPressed: widget.enabled ? _toggleVisibility : null,
                tooltip: _obscureText ? 'Show password' : 'Hide password',
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints: BoxConstraints.tightFor(width: 36.r, height: 22.h),
                iconSize: 20.r,
                icon: Icon(
                  _obscureText
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              )
            : null);

    final baseDecoration = widget.decoration ?? const InputDecoration();
    final effectiveDecoration = baseDecoration.copyWith(
      labelText: baseDecoration.labelText ?? widget.label,
      hintText: baseDecoration.hintText ?? widget.hint,
      hintStyle:
          baseDecoration.hintStyle ??
          ResTextStyles.body.copyWith(
            fontSize: 13.5.sp,
            color: ResColors.placeholder,
          ),
      prefixIcon: baseDecoration.prefixIcon ?? widget.prefixIcon,
      suffixIcon: baseDecoration.suffixIcon ?? effectiveSuffix,
      prefixIconConstraints:
          baseDecoration.prefixIconConstraints ??
          BoxConstraints(minWidth: 38.r, minHeight: 22.h, maxHeight: 24.h),
      suffixIconConstraints:
          baseDecoration.suffixIconConstraints ??
          BoxConstraints(minWidth: 38.r, minHeight: 22.h, maxHeight: 24.h),
      contentPadding:
          baseDecoration.contentPadding ??
          widget.contentPadding ??
          EdgeInsets.symmetric(horizontal: horizontalInset, vertical: 11.h),
      isDense: true,
      border:
          baseDecoration.border ??
          OutlineInputBorder(
            borderRadius: BorderRadius.circular(ResFonts.radiusInput.r),
          ),
      enabledBorder:
          baseDecoration.enabledBorder ??
          OutlineInputBorder(
            borderRadius: BorderRadius.circular(ResFonts.radiusInput.r),
            borderSide: BorderSide(color: colorScheme.outline),
          ),
      focusedBorder:
          baseDecoration.focusedBorder ??
          OutlineInputBorder(
            borderRadius: BorderRadius.circular(ResFonts.radiusInput.r),
            borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
          ),
      errorBorder:
          baseDecoration.errorBorder ??
          OutlineInputBorder(
            borderRadius: BorderRadius.circular(ResFonts.radiusInput.r),
            borderSide: BorderSide(color: colorScheme.error),
          ),
      focusedErrorBorder:
          baseDecoration.focusedErrorBorder ??
          OutlineInputBorder(
            borderRadius: BorderRadius.circular(ResFonts.radiusInput.r),
            borderSide: BorderSide(color: colorScheme.error, width: 1.5),
          ),
    );

    final hasTitle = widget.title != null && widget.title!.trim().isNotEmpty;
    final hasNote = widget.note != null && widget.note!.trim().isNotEmpty;
    final noteTextStyle = ResTextStyles.caption.copyWith(
      fontSize: 11.sp,
      height: 1.3,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasTitle) ...[
          Text(
            widget.title!,
            style: ResTextStyles.fieldLabel.copyWith(fontSize: 12.5.sp),
          ),
          SizedBox(height: 5.h),
        ],
        TextFormField(
          controller: widget.controller,
          initialValue: widget.initialValue,
          focusNode: widget.focusNode,
          obscureText: _obscureText,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          inputFormatters: widget.inputFormatters,
          readOnly: widget.readOnly,
          enabled: widget.enabled,
          validator: widget.validator,
          autovalidateMode: widget.autovalidateMode,
          maxLines: _obscureText ? 1 : widget.maxLines,
          minLines: widget.minLines,
          maxLength: widget.maxLength,
          textCapitalization: widget.textCapitalization,
          autofillHints: widget.autofillHints,
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onFieldSubmitted,
          onTap: widget.onTap,
          style: ResTextStyles.body.copyWith(fontSize: 13.5.sp),
          decoration: effectiveDecoration,
        ),
        if (hasNote) ...[
          SizedBox(height: 4.h),
          Text.rich(
            TextSpan(
              text: 'NOTE: ',
              style: noteTextStyle.copyWith(
                fontWeight: FontWeight.w700,
                color: ResColors.ink,
              ),
              children: [TextSpan(text: widget.note!, style: noteTextStyle)],
            ),
          ),
        ],
      ],
    );
  }
}
