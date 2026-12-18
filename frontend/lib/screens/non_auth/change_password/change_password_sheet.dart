import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/non_auth/change_password/bloc/change_password_cubit.dart';
import 'package:civic_connect/screens/non_auth/change_password/bloc/change_password_state.dart';
import 'package:civic_connect/screens/non_auth/change_password/repo/change_password_repo.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/utils/validators/validator.dart';
import 'package:civic_connect/widget/view/common_button.dart';
import 'package:civic_connect/widget/view/common_textfield.dart';

/// Opens the modal bottom sheet allowing users to set and confirm a new
/// password after confirming their current password. Returns `true` when updated.
Future<bool?> showChangePasswordSheet({
  required BuildContext context,
  required ApiBaseHelper apiHelper,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ResColors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(ResFonts.radiusDialog.r),
      ),
    ),
    builder: (_) => BlocProvider(
      create: (_) => ChangePasswordCubit(ChangePasswordRepo(apiHelper)),
      child: const ChangePasswordSheet(),
    ),
  );
}

/// Overflow-safe bottom sheet allowing users to set and confirm a new password.
class ChangePasswordSheet extends StatefulWidget {
  const ChangePasswordSheet({super.key});

  @override
  State<ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<ChangePasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _passwordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    unawaited(
      AppTelemetry.logScreenView(
        screenName: 'change_password_sheet',
        screenClass: 'ChangePasswordSheet',
      ),
    );
  }

  @override
  void dispose() {
    _currentController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  void _onUpdatePasswordPressed() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    unawaited(AppTelemetry.logEvent('change_password_attempt'));
    context.read<ChangePasswordCubit>().submit(
      currentPassword: _currentController.text,
      newPassword: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final isWide =
        MediaQuery.sizeOf(context).width >= AppConstants.desktopBreakpoint;
    final horizontalPadding = isWide ? ResFonts.spaceXl.r : ResFonts.spaceXl.w;

    return BlocConsumer<ChangePasswordCubit, ChangePasswordState>(
      listener: (context, state) {
        if (state is ChangePasswordFailure) {
          unawaited(
            AppTelemetry.logEvent(
              'change_password_failure',
              parameters: {'reason': state.message},
            ),
          );
        } else if (state is ChangePasswordSuccess) {
          unawaited(AppTelemetry.logEvent('change_password_success'));
          Navigator.of(context).pop(true);
        }
      },
      builder: (context, state) {
        final isLoading = state is ChangePasswordLoading;
        final errorMessage = state is ChangePasswordFailure
            ? state.message
            : null;

        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: viewInsetsBottom),
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  16.h,
                  horizontalPadding,
                  24.h,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40.w,
                          height: 4.h,
                          decoration: BoxDecoration(
                            color: ResColors.line,
                            borderRadius: BorderRadius.circular(2.r),
                          ),
                        ),
                      ),
                      SizedBox(height: 18.h),
                      Text(
                        'Set a new password',
                        style: ResTextStyles.h1.copyWith(fontSize: 22.sp),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        'Changing your password signs you out on all devices.',
                        style: ResTextStyles.subtitle.copyWith(fontSize: 13.sp),
                      ),
                      SizedBox(height: 18.h),
                      CommonTextField(
                        title: 'Current password',
                        controller: _currentController,
                        hint: 'Enter current password',
                        isPassword: true,
                        enabled: !isLoading,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.password],
                        validator: (value) => Validator.isEmpty(
                          value,
                          fieldName: 'Current password',
                        ),
                        onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                      ),
                      SizedBox(height: 16.h),
                      CommonTextField(
                        title: 'New password',
                        controller: _passwordController,
                        focusNode: _passwordFocus,
                        hint: 'Enter new password',
                        note:
                            'Password must be at least 8 characters long and include at least one uppercase letter, one lowercase letter, one number, and one special character.',
                        isPassword: true,
                        enabled: !isLoading,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (value) => Validator.isPassword(
                          value,
                          minLength: AppConstants.passwordMinLength,
                        ),
                        onFieldSubmitted: (_) =>
                            _confirmPasswordFocus.requestFocus(),
                      ),
                      SizedBox(height: 16.h),
                      CommonTextField(
                        title: 'Confirm new password',
                        controller: _confirmPasswordController,
                        focusNode: _confirmPasswordFocus,
                        hint: 'Re-enter new password',
                        note:
                            'Confirm password must match the original password.',
                        isPassword: true,
                        enabled: !isLoading,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (value) => Validator.isConfirmPassword(
                          value,
                          _passwordController.text,
                        ),
                        onFieldSubmitted: (_) => _onUpdatePasswordPressed(),
                      ),
                      if (errorMessage != null) ...[
                        SizedBox(height: 10.h),
                        Text(
                          errorMessage,
                          style: ResTextStyles.caption.copyWith(
                            fontSize: 12.sp,
                            color: ResColors.statusReportedText,
                          ),
                        ),
                      ],
                      SizedBox(height: 20.h),
                      CommonButton(
                        label: 'Update password',
                        isLoading: isLoading,
                        onPressed: _onUpdatePasswordPressed,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
