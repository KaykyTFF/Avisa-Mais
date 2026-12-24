import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/error_feedback.dart';
import '../../../core/theme/app_colors.dart';
import '../../../widgets/app_primary_button.dart';
import '../../../widgets/app_text_field.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/reset_password/reset_password_confirm_step.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _emailController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  final _authViewModel = AppDependencies.instance.authViewModel;

  bool _codeSent = false;
  bool _obscurePassword = true;
  String _enteredCode = '';

  @override
  void dispose() {
    _emailController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSendCode() async {
    if (!(_emailFormKey.currentState?.validate() ?? false)) return;

    final ok = await _authViewModel.requestPasswordReset(
      _emailController.text.trim(),
    );
    if (!mounted) return;

    if (!ok) {
      final error = _authViewModel.error;
      if (error != null) {
        ErrorFeedback.showSnackBar(context, error);
      }
      return;
    }

    setState(() => _codeSent = true);
  }

  Future<void> _handleConfirmReset() async {
    if (_enteredCode.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, informe os 6 dígitos do código recebido.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    if (!(_resetFormKey.currentState?.validate() ?? false)) return;

    final ok = await _authViewModel.confirmPasswordReset(
      email: _emailController.text.trim(),
      code: _enteredCode,
      newPassword: _newPasswordController.text,
    );
    if (!mounted) return;

    if (!ok) {
      final error = _authViewModel.error;
      if (error != null) {
        ErrorFeedback.showSnackBar(context, error);
      }
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(
              Icons.check_circle,
              color: AppColors.primaryYellowDark,
              size: 28,
            ),
            SizedBox(width: 10),
            Flexible(child: Text('Senha Redefinida!')),
          ],
        ),
        content: const Text(
          'Sua senha foi atualizada com sucesso. Faça login com a nova senha.',
          style: TextStyle(fontSize: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text(
              'VOLTAR AO LOGIN',
              style: TextStyle(
                color: AppColors.primaryYellowDark,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleResendCode() async {
    final ok = await _authViewModel.requestPasswordReset(
      _emailController.text.trim(),
    );
    if (!mounted) return;

    if (!ok) {
      final error = _authViewModel.error;
      if (error != null) {
        ErrorFeedback.showSnackBar(context, error);
      }
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.textDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: const Row(
          children: [
            Icon(Icons.mail_outline, color: Colors.white),
            SizedBox(width: 10),
            Expanded(child: Text('Código reenviado para seu e-mail!')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBackButton: true,
      onBackPressed: () {
        if (_codeSent) {
          setState(() => _codeSent = false);
        } else {
          Navigator.of(context).pop();
        }
      },
      child: ListenableBuilder(
        listenable: _authViewModel,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_codeSent) ...[
              const Text(
                'Recuperar Senha',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF111827),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Digite seu e-mail para receber o código de 6 dígitos.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 24),
              Form(
                key: _emailFormKey,
                child: AppTextField(
                  label: 'E-mail',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  hintText: 'Digite seu e-mail',
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor, digite seu e-mail';
                    }
                    if (!value.contains('@') || !value.contains('.')) {
                      return 'Digite um e-mail válido';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 24),
              AppPrimaryButton(
                text: 'Enviar Código',
                isLoading: _authViewModel.isLoading,
                onPressed: _handleSendCode,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Lembrou a senha? ',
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
            ] else
              ResetPasswordConfirmStep(
                formKey: _resetFormKey,
                email: _emailController.text.trim(),
                newPasswordController: _newPasswordController,
                confirmPasswordController: _confirmPasswordController,
                obscurePassword: _obscurePassword,
                isLoading: _authViewModel.isLoading,
                onCodeChanged: (code) => _enteredCode = code,
                onTogglePassword: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                onResendCode: _handleResendCode,
                onSubmit: _handleConfirmReset,
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
