import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/error_feedback.dart';
import '../../../core/theme/app_colors.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_primary_button.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/otp_code_input.dart';

class RegisterVerifyScreen extends StatefulWidget {
  final String email;

  const RegisterVerifyScreen({
    super.key,
    this.email = '',
  });

  @override
  State<RegisterVerifyScreen> createState() => _RegisterVerifyScreenState();
}

class _RegisterVerifyScreenState extends State<RegisterVerifyScreen> {
  final _authViewModel = AppDependencies.instance.authViewModel;
  String _enteredCode = '';

  Future<void> _handleConfirm() async {
    if (_enteredCode.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Por favor, digite os 6 dígitos do código de confirmação.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final ok = await _authViewModel.verifyEmailOtp(
      email: widget.email,
      code: _enteredCode,
    );
    if (!mounted) return;

    if (!ok) {
      final error = _authViewModel.error;
      if (error != null) {
        ErrorFeedback.showSnackBar(context, error);
      }
      return;
    }

    final verifiedName = _authViewModel.currentUser?.name.trim() ?? '';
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
            Flexible(child: Text('Cadastro Ativado!')),
          ],
        ),
        content: const Text(
          'Sua conta foi verificada com sucesso e sua sessão já está ativa.',
          style: TextStyle(fontSize: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pushNamedAndRemoveUntil(
                AppRoutes.home,
                (route) => false,
                arguments: verifiedName.isEmpty ? 'Usuário' : verifiedName,
              );
            },
            child: const Text(
              'ENTRAR NO APP',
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
    final ok = await _authViewModel.resendEmailOtp(widget.email);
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
            Expanded(child: Text('Novo código reenviado para seu e-mail!')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final targetEmail = widget.email.isEmpty ? 'seu e-mail' : widget.email;

    return AuthScaffold(
      showBackButton: true,
      child: ListenableBuilder(
        listenable: _authViewModel,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Verificar Código',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: Color(0xFF111827),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Por favor, digite o código de 6 dígitos enviado para $targetEmail.',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 28),
            OtpCodeInput(
              length: 6,
              onChanged: (code) => _enteredCode = code,
              onCompleted: (code) => _enteredCode = code,
            ),
            const SizedBox(height: 28),
            Center(
              child: Column(
                children: [
                  const Text(
                    'Não recebeu o código?',
                    style: TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: _authViewModel.isLoading ? null : _handleResendCode,
                    child: const Text(
                      'Reenviar código',
                      style: TextStyle(
                        color: AppColors.textYellowLink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            AppPrimaryButton(
              text: 'Verificar Código',
              isLoading: _authViewModel.isLoading,
              onPressed: _handleConfirm,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
