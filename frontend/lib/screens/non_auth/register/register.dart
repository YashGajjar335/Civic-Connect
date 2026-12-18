import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/screens/non_auth/otp_verification/otp_verification_sheet.dart';
import 'package:civic_connect/screens/non_auth/otp_verification/repo/otp_verification_repo.dart';
import 'package:civic_connect/screens/non_auth/register/bloc/register_cubit.dart';
import 'package:civic_connect/screens/non_auth/register/bloc/register_state.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/services/local_session_store.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/utils/validators/validator.dart';
import 'package:civic_connect/widget/ui/auth_split_layout.dart';
import 'package:civic_connect/widget/ui/civic_brand_logo.dart';
import 'package:civic_connect/widget/view/common_button.dart';
import 'package:civic_connect/widget/view/common_textfield.dart';

/// Non-authenticated sign-up screen for Civic Connect.
class RegisterScreen extends StatelessWidget {
  /// Optional API helper forwarded to the OTP verification bottom sheet.
  final ApiBaseHelper? apiHelper;

  /// Creates a [RegisterScreen].
  const RegisterScreen({super.key, this.apiHelper});

  @override
  Widget build(BuildContext context) {
    return AuthSplitLayout(child: _RegisterFormBody(apiHelper: apiHelper));
  }
}

class _RegisterFormBody extends StatefulWidget {
  final ApiBaseHelper? apiHelper;

  const _RegisterFormBody({this.apiHelper});

  @override
  State<_RegisterFormBody> createState() => _RegisterFormBodyState();
}

class _RegisterFormBodyState extends State<_RegisterFormBody> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _aadhaarController = TextEditingController();

  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();
  final _aadhaarFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    unawaited(
      AppTelemetry.logScreenView(
        screenName: 'register_screen',
        screenClass: 'RegisterScreen',
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _aadhaarController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    _aadhaarFocus.dispose();
    super.dispose();
  }

  Future<void> _openSignUpOtpSheet(LoginSession pendingSession) async {
    final otpResult = await showOtpVerificationSheet(
      context: context,
      email: pendingSession.email,
      purpose: OtpPurpose.signUp,
      pendingSession: pendingSession,
      apiHelper: widget.apiHelper,
    );
    if (!mounted || otpResult == null) return;
    final verifiedSession = otpResult.session ?? pendingSession;
    unawaited(LocalSessionStore.instance.saveSession(verifiedSession));
    unawaited(AppTelemetry.setUserId(verifiedSession.email));
    await Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (_) => false,
      arguments: verifiedSession,
    );
  }

  void _onCreateAccountPressed() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    unawaited(AppTelemetry.logEvent('sign_up_attempt'));
    context.read<RegisterCubit>().submit(
      fullName: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      aadhaarNumber: _aadhaarController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegisterCubit, RegisterState>(
      listener: (context, state) {
        if (state is RegisterFailure) {
          unawaited(
            AppTelemetry.logEvent(
              'sign_up_failure',
              parameters: {'reason': state.message},
            ),
          );
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.message)));
        } else if (state is RegisterSuccess) {
          _aadhaarController.clear();
          unawaited(
            AppTelemetry.logEvent(
              'sign_up_submitted',
              parameters: {'method': 'email'},
            ),
          );
          unawaited(_openSignUpOtpSheet(state.session));
        }
      },
      builder: (context, state) {
        final isLoading = state is RegisterLoading;
        final safePadding = MediaQuery.paddingOf(context);
        final isWide =
            MediaQuery.sizeOf(context).width >= AppConstants.desktopBreakpoint;
        final horizontalPadding = isWide
            ? ResFonts.spaceLg.r
            : ResFonts.spaceLg.w;
        final topPadding = math.max(12.h, safePadding.top);
        final bottomPadding = math.max(12.h, safePadding.bottom);
        final fieldPadding = EdgeInsets.symmetric(
          horizontal: isWide ? 12.r : 12.w,
          vertical: 10.h,
        );

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: LayoutBuilder(
            builder: (context, viewportConstraints) {
              final minContentHeight = math.max(
                0.0,
                viewportConstraints.maxHeight - topPadding - bottomPadding,
              );

              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  topPadding,
                  horizontalPadding,
                  bottomPadding,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: AppConstants.railMaxWidth,
                      minHeight: minContentHeight,
                    ),
                    child: Center(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: CivicBrandLogo(
                                emblemSize: 28,
                                fontSize: 18,
                              ),
                            ),
                            SizedBox(height: 10.h),
                            Text(
                              'Create an account',
                              style: ResTextStyles.authTitle.copyWith(
                                fontSize: 23.sp,
                              ),
                            ),
                            SizedBox(height: 3.h),
                            Text(
                              'Create your resident account to report and track civic issues.',
                              style: ResTextStyles.subtitle.copyWith(
                                fontSize: 12.sp,
                              ),
                            ),
                            SizedBox(height: 14.h),
                            CommonTextField(
                              title: 'Full name',
                              controller: _nameController,
                              focusNode: _nameFocus,
                              hint: 'Enter your full name',
                              enabled: !isLoading,
                              contentPadding: fieldPadding,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              inputFormatters: [
                                LengthLimitingTextInputFormatter(50),
                              ],
                              validator: (value) => Validator.isName(
                                value,
                                fieldName: 'Full name',
                              ),
                              onFieldSubmitted: (_) =>
                                  _emailFocus.requestFocus(),
                            ),
                            SizedBox(height: 10.h),
                            CommonTextField(
                              title: 'Email',
                              controller: _emailController,
                              focusNode: _emailFocus,
                              hint: 'Enter your email address',
                              enabled: !isLoading,
                              contentPadding: fieldPadding,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              validator: Validator.isEmail,
                              onFieldSubmitted: (_) =>
                                  _passwordFocus.requestFocus(),
                            ),
                            SizedBox(height: 10.h),
                            CommonTextField(
                              title: 'Password',
                              controller: _passwordController,
                              focusNode: _passwordFocus,
                              hint: 'Enter your password',
                              note:
                                  'Password must be at least 8 characters long and include at least one uppercase letter, one lowercase letter, one number, and one special character.',
                              isPassword: true,
                              enabled: !isLoading,
                              contentPadding: fieldPadding,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.newPassword],
                              validator: (value) => Validator.isPassword(
                                value,
                                minLength: AppConstants.passwordMinLength,
                              ),
                              onFieldSubmitted: (_) =>
                                  _confirmPasswordFocus.requestFocus(),
                            ),
                            SizedBox(height: 10.h),
                            CommonTextField(
                              title: 'Confirm password',
                              controller: _confirmPasswordController,
                              focusNode: _confirmPasswordFocus,
                              hint: 'Re-enter your password',
                              note:
                                  'Confirm password must match the original password.',
                              isPassword: true,
                              enabled: !isLoading,
                              contentPadding: fieldPadding,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.newPassword],
                              validator: (value) => Validator.isConfirmPassword(
                                value,
                                _passwordController.text,
                              ),
                              onFieldSubmitted: (_) =>
                                  _aadhaarFocus.requestFocus(),
                            ),
                            SizedBox(height: 10.h),
                            CommonTextField(
                              title: 'Aadhaar number',
                              controller: _aadhaarController,
                              focusNode: _aadhaarFocus,
                              hint: 'Enter 12-digit Aadhaar number',
                              note:
                                  'Required for resident identity verification when submitting civic reports.',
                              enabled: !isLoading,
                              contentPadding: fieldPadding,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.done,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(
                                  AppConstants.aadhaarLength,
                                ),
                              ],
                              validator: Validator.isAadhaar,
                              onFieldSubmitted: (_) =>
                                  _onCreateAccountPressed(),
                            ),
                            SizedBox(height: 14.h),
                            CommonButton(
                              label: 'Create account',
                              minHeight: 42,
                              isLoading: isLoading,
                              onPressed: _onCreateAccountPressed,
                            ),
                            SizedBox(height: 8.h),
                            CommonButton(
                              label: 'Already registered? Sign in',
                              variant: CommonButtonVariant.soft,
                              minHeight: 42,
                              onPressed: isLoading
                                  ? null
                                  : () {
                                      FocusScope.of(context).unfocus();
                                      unawaited(
                                        AppTelemetry.logEvent(
                                          'navigate_to_login',
                                        ),
                                      );
                                      final navigator = Navigator.of(context);
                                      if (navigator.canPop()) {
                                        navigator.pop();
                                      } else {
                                        navigator.pushReplacementNamed(
                                          AppRoutes.login,
                                        );
                                      }
                                    },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
