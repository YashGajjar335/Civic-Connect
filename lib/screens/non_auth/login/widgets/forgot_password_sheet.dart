import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/non_auth/login/bloc/login_cubit.dart';
import 'package:civic_connect/screens/non_auth/login/bloc/login_state.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/utils/validators/validator.dart';
import 'package:civic_connect/widget/view/common_button.dart';
import 'package:civic_connect/widget/view/common_textfield.dart';

/// Overflow-safe bottom sheet collecting the user's email for password reset.
class ForgotPasswordSheet extends StatefulWidget {
  /// Optional initial email pre-filled from [LoginScreen].
  final String initialEmail;

  /// Creates a [ForgotPasswordSheet].
  const ForgotPasswordSheet({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<ForgotPasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _emailFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  void _onSendOtpPressed() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    unawaited(AppTelemetry.logEvent('forgot_password_submit'));
    context.read<LoginCubit>().requestPasswordReset(
      email: _emailController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final isWide =
        MediaQuery.sizeOf(context).width >= AppConstants.desktopBreakpoint;
    final horizontalPadding = isWide ? ResFonts.spaceXl.r : ResFonts.spaceXl.w;

    return BlocConsumer<LoginCubit, LoginState>(
      listener: (context, state) {
        if (state is ForgotPasswordOtpSent) {
          Navigator.of(context).pop(state.email);
        }
      },
      builder: (context, state) {
        final isLoading = state is ForgotPasswordLoading;
        final errorMessage = state is ForgotPasswordFailure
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
                        'Forgot password',
                        style: ResTextStyles.h1.copyWith(fontSize: 22.sp),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        'Enter your registered email address to receive a verification OTP.',
                        style: ResTextStyles.subtitle.copyWith(fontSize: 13.sp),
                      ),
                      SizedBox(height: 18.h),
                      CommonTextField(
                        title: 'Email',
                        controller: _emailController,
                        focusNode: _emailFocus,
                        hint: 'Enter your email address',
                        enabled: !isLoading,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.email],
                        validator: Validator.isEmail,
                        onFieldSubmitted: (_) => _onSendOtpPressed(),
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
                        label: 'Send OTP',
                        isLoading: isLoading,
                        onPressed: _onSendOtpPressed,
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
