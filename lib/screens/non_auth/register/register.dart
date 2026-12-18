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

/// Non-authenticated sign-up screen matching the Civic Connect prototype.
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
  final _aadhaarController = TextEditingController();

  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _aadhaarFocus = FocusNode();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _aadhaarController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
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
                      'Use fictional details for this local demo.',
                      style: ResTextStyles.subtitle,
                    ),
                    const SizedBox(height: 24),
                    _buildFieldLabel('Full name'),
                    const SizedBox(height: 7),
                    CommonTextField(
                      controller: _nameController,
                      focusNode: _nameFocus,
                      hint: 'Demo resident',
                      enabled: !isLoading,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [LengthLimitingTextInputFormatter(50)],
                      validator: Validator.isName,
                      onFieldSubmitted: (_) => _emailFocus.requestFocus(),
                    ),
                    const SizedBox(height: 18),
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
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      validator: (value) => Validator.isPassword(
                        value,
                        minLength: AppConstants.loginPasswordMinLength,
                        requireUppercase: false,
                        requireLowercase: false,
                        requireDigit: false,
                      ),
                      onFieldSubmitted: (_) => _aadhaarFocus.requestFocus(),
                    ),
                    const SizedBox(height: 18),
                    _buildFieldLabel('Aadhaar number · Demo only'),
                    const SizedBox(height: 7),
                    CommonTextField(
                      controller: _aadhaarController,
                      focusNode: _aadhaarFocus,
                      hint: '999999999999',
                      enabled: !isLoading,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(12),
                      ],
                      validator: (value) => Validator.isNumeric(
                        value,
                        exactLength: 12,
                        fieldName: 'Aadhaar number',
                      ),
                      onFieldSubmitted: (_) => _onCreateAccountPressed(),
                    ),
                    const SizedBox(height: 9),
                    const Text(
                      'Use 12 dummy digits. The number is discarded without government verification.',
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
                    const SizedBox(height: 12),
                    CommonButton(
                      label: 'Explore demo',
                      variant: CommonButtonVariant.link,
                      trailingIcon: const Icon(Icons.arrow_forward, size: 16),
                      onPressed: isLoading
                          ? null
                          : () =>
                                context.read<RegisterCubit>().continueAsDemo(),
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
