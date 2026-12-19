import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/non_auth/login/bloc/login_cubit.dart';
import 'package:civic_connect/screens/non_auth/login/bloc/login_state.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/services/auth_session_cubit.dart';
import 'package:civic_connect/services/local_session_store.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/utils/validators/validator.dart';
import 'package:civic_connect/widget/ui/auth_split_layout.dart';
import 'package:civic_connect/widget/ui/civic_brand_logo.dart';
import 'package:civic_connect/widget/view/common_button.dart';
import 'package:civic_connect/widget/view/common_textfield.dart';

/// Non-authenticated login screen for Civic Connect.
class LoginScreen extends StatelessWidget {
  /// Creates a [LoginScreen].
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AuthSplitLayout(child: _LoginFormBody());
  }
}

class _LoginFormBody extends StatefulWidget {
  const _LoginFormBody();

  @override
  State<_LoginFormBody> createState() => _LoginFormBodyState();
}

class _LoginFormBodyState extends State<_LoginFormBody> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    unawaited(
      AppTelemetry.logScreenView(
        screenName: 'login_screen',
        screenClass: 'LoginScreen',
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _onSignInPressed() {
    if (_autovalidateMode != AutovalidateMode.onUserInteraction) {
      setState(() {
        _autovalidateMode = AutovalidateMode.onUserInteraction;
      });
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    unawaited(AppTelemetry.logEvent('login_attempt'));
    context.read<LoginCubit>().signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  void _onCreateAccountPressed() {
    FocusScope.of(context).unfocus();
    unawaited(AppTelemetry.logEvent('navigate_to_register'));
    Navigator.of(context).pushNamed(AppRoutes.register);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LoginCubit, LoginState>(
      listener: (context, state) async {
        if (state is LoginFailure) {
          unawaited(
            AppTelemetry.logEvent(
              'login_failure',
              parameters: {'reason': state.message},
            ),
          );
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.message)));
        } else if (state is LoginSuccess) {
          final authCubit = AuthSessionCubit.maybeOf(context);
          if (authCubit != null) {
            await authCubit.setAuthenticatedSession(state.session);
          } else {
            await LocalSessionStore.instance.saveSession(state.session);
          }
          if (!context.mounted) return;

          unawaited(
            AppTelemetry.logEvent(
              'login_success',
              parameters: {'method': 'email'},
            ),
          );
          Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.home,
            (_) => false,
            arguments: state.session,
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is LoginLoading;

        final safePadding = MediaQuery.paddingOf(context);
        final isWide =
            MediaQuery.sizeOf(context).width >= AppConstants.desktopBreakpoint;
        final horizontalPadding = isWide
            ? ResFonts.spaceXl.r
            : ResFonts.spaceXl.w;

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppConstants.railMaxWidth,
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  32.h + safePadding.top,
                  horizontalPadding,
                  32.h + safePadding.bottom,
                ),
                child: Form(
                  key: _formKey,
                  autovalidateMode: _autovalidateMode,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: CivicBrandLogo(),
                      ),
                      SizedBox(height: 32.h),
                      Text(
                        'Welcome back',
                        style: ResTextStyles.authTitle.copyWith(
                          fontSize: 29.sp,
                        ),
                      ),
                      SizedBox(height: 7.h),
                      Text(
                        'Sign in to view your local reports and saved places.',
                        style: ResTextStyles.subtitle.copyWith(fontSize: 14.sp),
                      ),
                      SizedBox(height: 24.h),
                      CommonTextField(
                        title: 'Email',
                        controller: _emailController,
                        focusNode: _emailFocus,
                        hint: 'Enter your email address',
                        enabled: !isLoading,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        validator: Validator.isEmail,
                        onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                      ),
                      SizedBox(height: 18.h),
                      CommonTextField(
                        title: 'Password',
                        controller: _passwordController,
                        focusNode: _passwordFocus,
                        hint: 'Enter your password',
                        isPassword: true,
                        enabled: !isLoading,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        validator: (value) => Validator.isPassword(
                          value,
                          minLength: AppConstants.passwordMinLength,
                        ),
                        onFieldSubmitted: (_) => _onSignInPressed(),
                      ),
                      SizedBox(height: 14.h),
                      CommonButton(
                        label: 'Sign in',
                        isLoading: isLoading,
                        onPressed: _onSignInPressed,
                      ),
                      SizedBox(height: 14.h),
                      CommonButton(
                        label: 'Create an account',
                        variant: CommonButtonVariant.soft,
                        onPressed: isLoading ? null : _onCreateAccountPressed,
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
