import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/non_auth/register/bloc/register_cubit.dart';
import 'package:civic_connect/screens/non_auth/register/bloc/register_state.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/utils/validators/validator.dart';
import 'package:civic_connect/widget/ui/auth_split_layout.dart';
import 'package:civic_connect/widget/ui/civic_brand_logo.dart';
import 'package:civic_connect/widget/view/common_button.dart';
import 'package:civic_connect/widget/view/common_textfield.dart';

/// Non-authenticated sign-up screen for Civic Connect.
class RegisterScreen extends StatelessWidget {
  /// Creates a [RegisterScreen].
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AuthSplitLayout(child: _RegisterFormBody());
  }
}

class _RegisterFormBody extends StatefulWidget {
  const _RegisterFormBody();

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
          unawaited(AppTelemetry.setUserId(state.session.email));
          unawaited(
            AppTelemetry.logEvent(
              'sign_up_success',
              parameters: {'method': 'email'},
            ),
          );
          Navigator.of(
            context,
          ).pushReplacementNamed(AppRoutes.home, arguments: state.session);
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
        final fieldPadding = EdgeInsets.symmetric(
          horizontal: isWide ? 12.r : 12.w,
          vertical: 9.h,
        );

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppConstants.railMaxWidth,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                math.max(10.h, safePadding.top),
                horizontalPadding,
                math.max(10.h, safePadding.bottom),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: CivicBrandLogo(emblemSize: 26, fontSize: 17),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      'Create an account',
                      style: ResTextStyles.authTitle.copyWith(fontSize: 22.sp),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Create your resident account to report and track civic issues.',
                      style: ResTextStyles.subtitle.copyWith(fontSize: 12.sp),
                    ),
                    SizedBox(height: 12.h),
                    _buildFieldLabel('Full name'),
                    SizedBox(height: 3.h),
                    CommonTextField(
                      controller: _nameController,
                      focusNode: _nameFocus,
                      hint: 'Enter your full name',
                      enabled: !isLoading,
                      contentPadding: fieldPadding,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [LengthLimitingTextInputFormatter(50)],
                      validator: (value) =>
                          Validator.isName(value, fieldName: 'Full name'),
                      onFieldSubmitted: (_) => _emailFocus.requestFocus(),
                    ),
                    SizedBox(height: 8.h),
                    _buildFieldLabel('Email'),
                    SizedBox(height: 3.h),
                    CommonTextField(
                      controller: _emailController,
                      focusNode: _emailFocus,
                      hint: 'Enter your email address',
                      enabled: !isLoading,
                      contentPadding: fieldPadding,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      validator: Validator.isEmail,
                      onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                    ),
                    SizedBox(height: 8.h),
                    _buildFieldLabel('Password'),
                    SizedBox(height: 3.h),
                    CommonTextField(
                      controller: _passwordController,
                      focusNode: _passwordFocus,
                      hint: 'Enter your password',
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
                    SizedBox(height: 4.h),
                    _buildPasswordRequirementsNote(),
                    SizedBox(height: 8.h),
                    _buildFieldLabel('Confirm password'),
                    SizedBox(height: 3.h),
                    CommonTextField(
                      controller: _confirmPasswordController,
                      focusNode: _confirmPasswordFocus,
                      hint: 'Re-enter your password',
                      isPassword: true,
                      enabled: !isLoading,
                      contentPadding: fieldPadding,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      validator: (value) => Validator.isConfirmPassword(
                        value,
                        _passwordController.text,
                      ),
                      onFieldSubmitted: (_) => _aadhaarFocus.requestFocus(),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      'Confirm password must match the original password.',
                      style: ResTextStyles.caption.copyWith(fontSize: 11.sp),
                    ),
                    SizedBox(height: 8.h),
                    _buildFieldLabel('Aadhaar number'),
                    SizedBox(height: 3.h),
                    CommonTextField(
                      controller: _aadhaarController,
                      focusNode: _aadhaarFocus,
                      hint: 'Enter 12-digit Aadhaar number',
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
                      onFieldSubmitted: (_) => _onCreateAccountPressed(),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      'Required for resident identity verification when submitting civic reports.',
                      style: ResTextStyles.caption.copyWith(fontSize: 11.sp),
                    ),
                    SizedBox(height: 12.h),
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
                              unawaited(
                                AppTelemetry.logEvent('navigate_to_login'),
                              );
                              Navigator.of(
                                context,
                              ).pushReplacementNamed(AppRoutes.login);
                            },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFieldLabel(String text) {
    return Text(
      text,
      style: ResTextStyles.fieldLabel.copyWith(fontSize: 12.5.sp),
    );
  }

  Widget _buildPasswordRequirementsNote() {
    const requirements = [
      'Must contain a capital letter',
      'Must contain a small letter',
      'Must contain a number',
      'Must contain a special character',
      'Minimum 8 characters',
    ];
    final noteStyle = ResTextStyles.caption.copyWith(
      fontSize: 10.5.sp,
      height: 1.25,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Password must contain:', style: noteStyle),
        SizedBox(height: 2.h),
        for (final requirement in requirements)
          Padding(
            padding: EdgeInsets.only(left: 4.w, top: 1.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('• ', style: noteStyle),
                Expanded(child: Text(requirement, style: noteStyle)),
              ],
            ),
          ),
      ],
    );
  }
}
