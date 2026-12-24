import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/error_feedback.dart';
import '../../../core/theme/app_colors.dart';
import '../../../routes/app_router.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_primary_button.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/register/register_form_fields.dart';
import '../widgets/register/register_terms_checkbox.dart';
import '../widgets/social_auth_buttons.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _authViewModel = AppDependencies.instance.authViewModel;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreeToTerms = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_agreeToTerms) {
      ErrorFeedback.showMessage(
        context,
        title: 'Termos e Condições',
        message: 'Você precisa concordar com os Termos e Condições para continuar.',
      );
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final email = _emailController.text.trim();
    final ok = await _authViewModel.register(
      name: _nameController.text.trim(),
      email: email,
      password: _passwordController.text,
    );
    if (!mounted) return;

    if (!ok) {
      final error = _authViewModel.error;
      if (error != null) {
        ErrorFeedback.showSnackBar(context, error);
      }
      return;
    }

    Navigator.of(context).pushNamed(
      AppRoutes.registerVerify,
      arguments: RegisterVerifyRouteArgs(email: email),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBackButton: true,
      child: ListenableBuilder(
        listenable: _authViewModel,
        builder: (context, _) => Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Criar Conta',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF111827),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Preencha os dados abaixo para se cadastrar.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 24),
              RegisterFormFields(
                nameController: _nameController,
                emailController: _emailController,
                passwordController: _passwordController,
                confirmPasswordController: _confirmPasswordController,
                obscurePassword: _obscurePassword,
                obscureConfirmPassword: _obscureConfirmPassword,
                onTogglePassword: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                onToggleConfirmPassword: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
              ),
              const SizedBox(height: 14),
              RegisterTermsCheckbox(
                value: _agreeToTerms,
                onChanged: (val) => setState(() => _agreeToTerms = val),
              ),
              const SizedBox(height: 22),
              AppPrimaryButton(
                text: 'Cadastrar',
                isLoading: _authViewModel.isLoading,
                onPressed: _handleRegister,
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Expanded(
                    child: Divider(color: Color(0xFFE5E7EB), thickness: 1),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'ou',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Divider(color: Color(0xFFE5E7EB), thickness: 1),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const SocialAuthButtons(),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Já tem uma conta? ',
                    style: TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Entrar',
                      style: TextStyle(
                        color: AppColors.textYellowLink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
