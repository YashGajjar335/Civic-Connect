import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/non_auth/login/bloc/login_cubit.dart';
import 'package:civic_connect/screens/non_auth/login/bloc/login_state.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/utils/validators/validator.dart';
import 'package:civic_connect/widget/ui/auth_split_layout.dart';
import 'package:civic_connect/widget/ui/civic_brand_logo.dart';
import 'package:civic_connect/widget/view/common_button.dart';
import 'package:civic_connect/widget/view/common_textfield.dart';

/// Non-authenticated login screen matching the Civic Connect prototype.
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

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _onSignInPressed() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    context.read<LoginCubit>().signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  void _onCreateAccountPressed() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.register);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LoginCubit, LoginState>(
      listener: (context, state) {
        if (state is LoginFailure) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.message)));
        } else if (state is LoginSuccess) {
          Navigator.of(
            context,
          ).pushReplacementNamed(AppRoutes.home, arguments: state.session);
        }
      },
      builder: (context, state) {
        final isLoading = state is LoginLoading;

        final safePadding = MediaQuery.paddingOf(context);

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppConstants.railMaxWidth,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                ResFonts.spaceXl,
                32 + safePadding.top,
                ResFonts.spaceXl,
                32 + safePadding.bottom,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: CivicBrandLogo(),
                    ),
                    const SizedBox(height: 32),
                    const Text('Welcome back', style: ResTextStyles.authTitle),
                    const SizedBox(height: 7),
                    const Text(
                      'Sign in to view your local reports and saved places.',
                      style: ResTextStyles.subtitle,
                    ),
                    const SizedBox(height: 24),
                    _buildFieldLabel('Email'),
                    const SizedBox(height: 7),
                    CommonTextField(
                      controller: _emailController,
                      focusNode: _emailFocus,
                      hint: 'name@example.com',
                      enabled: !isLoading,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      validator: Validator.isEmail,
                      onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                    ),
                    const SizedBox(height: 18),
                    _buildFieldLabel('Password'),
                    const SizedBox(height: 7),
                    CommonTextField(
                      controller: _passwordController,
                      focusNode: _passwordFocus,
                      hint: 'At least 6 characters',
                      isPassword: true,
                      enabled: !isLoading,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      validator: (value) => Validator.isPassword(
                        value,
                        minLength: AppConstants.loginPasswordMinLength,
                        requireUppercase: false,
                        requireLowercase: false,
                        requireDigit: false,
                      ),
                      onFieldSubmitted: (_) => _onSignInPressed(),
                    ),
                    const SizedBox(height: 24),
                    CommonButton(
                      label: 'Sign in',
                      isLoading: isLoading,
                      onPressed: _onSignInPressed,
                    ),
                    const SizedBox(height: 14),
                    CommonButton(
                      label: 'Create an account',
                      variant: CommonButtonVariant.soft,
                      onPressed: isLoading ? null : _onCreateAccountPressed,
                    ),
                    const SizedBox(height: 12),
                    CommonButton(
                      label: 'Explore demo',
                      variant: CommonButtonVariant.link,
                      trailingIcon: const Icon(Icons.arrow_forward, size: 16),
                      onPressed: isLoading
                          ? null
                          : () => context.read<LoginCubit>().continueAsDemo(),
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
    return Text(text, style: ResTextStyles.fieldLabel);
  }
}
