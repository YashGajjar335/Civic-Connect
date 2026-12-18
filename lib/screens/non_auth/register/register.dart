import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/non_auth/register/bloc/register_cubit.dart';
import 'package:civic_connect/screens/non_auth/register/bloc/register_state.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/utils/validators/validator.dart';
import 'package:civic_connect/widget/ui/auth_split_layout.dart';
import 'package:civic_connect/widget/ui/civic_brand_logo.dart';
import 'package:civic_connect/widget/view/common_button.dart';
import 'package:civic_connect/widget/view/common_textfield.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.message)));
        } else if (state is RegisterSuccess) {
          _aadhaarController.clear();
          Navigator.of(
            context,
          ).pushReplacementNamed(AppRoutes.home, arguments: state.session);
        }
      },
      builder: (context, state) {
        final isLoading = state is RegisterLoading;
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
                    const Text(
                      'Create an account',
                      style: ResTextStyles.authTitle,
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Create your resident account to report and track civic issues.',
                      style: ResTextStyles.subtitle,
                    ),
                    const SizedBox(height: 24),
                    _buildFieldLabel('Full name'),
                    const SizedBox(height: 7),
                    CommonTextField(
                      controller: _nameController,
                      focusNode: _nameFocus,
                      hint: 'Enter your full name',
                      enabled: !isLoading,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [LengthLimitingTextInputFormatter(50)],
                      validator: (value) =>
                          Validator.isName(value, fieldName: 'Full name'),
                      onFieldSubmitted: (_) => _emailFocus.requestFocus(),
                    ),
                    const SizedBox(height: 18),
                    _buildFieldLabel('Email'),
                    const SizedBox(height: 7),
                    CommonTextField(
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
                    const SizedBox(height: 18),
                    _buildFieldLabel('Password'),
                    const SizedBox(height: 7),
                    CommonTextField(
                      controller: _passwordController,
                      focusNode: _passwordFocus,
                      hint: '8+ chars with A-Z, a-z, 0-9 & symbol',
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
                    const SizedBox(height: 18),
                    _buildFieldLabel('Confirm password'),
                    const SizedBox(height: 7),
                    CommonTextField(
                      controller: _confirmPasswordController,
                      focusNode: _confirmPasswordFocus,
                      hint: 'Re-enter your password',
                      isPassword: true,
                      enabled: !isLoading,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      validator: (value) => Validator.isConfirmPassword(
                        value,
                        _passwordController.text,
                      ),
                      onFieldSubmitted: (_) => _aadhaarFocus.requestFocus(),
                    ),
                    const SizedBox(height: 18),
                    _buildFieldLabel('Aadhaar number'),
                    const SizedBox(height: 7),
                    CommonTextField(
                      controller: _aadhaarController,
                      focusNode: _aadhaarFocus,
                      hint: 'Enter 12-digit Aadhaar number',
                      enabled: !isLoading,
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
                    const SizedBox(height: 9),
                    const Text(
                      'Required for resident identity verification when submitting civic reports.',
                      style: ResTextStyles.caption,
                    ),
                    const SizedBox(height: 24),
                    CommonButton(
                      label: 'Create account',
                      isLoading: isLoading,
                      onPressed: _onCreateAccountPressed,
                    ),
                    const SizedBox(height: 14),
                    CommonButton(
                      label: 'Already registered? Sign in',
                      variant: CommonButtonVariant.soft,
                      onPressed: isLoading
                          ? null
                          : () => Navigator.of(
                              context,
                            ).pushReplacementNamed(AppRoutes.login),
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
