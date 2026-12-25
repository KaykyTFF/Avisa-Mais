import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../widgets/app_primary_button.dart';
import '../../../../widgets/app_text_field.dart';
import '../otp_code_input.dart';

class ResetPasswordConfirmStep extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final String email;
  final TextEditingController newPasswordController;
  final TextEditingController confirmPasswordController;
  final bool obscurePassword;
  final bool isLoading;
  final ValueChanged<String> onCodeChanged;
  final VoidCallback onTogglePassword;
  final VoidCallback onResendCode;
  final VoidCallback onSubmit;

  const ResetPasswordConfirmStep({
    super.key,
    required this.formKey,
    required this.email,
    required this.newPasswordController,
    required this.confirmPasswordController,
    required this.obscurePassword,
    required this.isLoading,
    required this.onCodeChanged,
    required this.onTogglePassword,
    required this.onResendCode,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final displayEmail = email.isEmpty ? 'seu e-mail' : email;

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Redefinir Senha',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: Color(0xFF111827),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Informe o código de 6 dígitos enviado para $displayEmail e crie uma nova senha.',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 24),
          OtpCodeInput(
            length: 6,
            onChanged: onCodeChanged,
            onCompleted: onCodeChanged,
          ),
          const SizedBox(height: 24),
          AppTextField(
            label: 'Nova Senha',
            controller: newPasswordController,
            obscureText: obscurePassword,
            hintText: 'Mínimo de 8 caracteres (letras e números)',
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Por favor, informe a nova senha';
              }
              if (value.length < 8) {
                return 'A senha deve ter pelo menos 8 caracteres';
              }
              return null;
            },
            suffixIcon: IconButton(
              tooltip: obscurePassword ? 'Mostrar senha' : 'Ocultar senha',
              icon: Icon(
                obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: const Color(0xFF6B7280),
                size: 20,
              ),
              onPressed: onTogglePassword,
            ),
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Confirmar Nova Senha',
            controller: confirmPasswordController,
            obscureText: obscurePassword,
            hintText: 'Repita a nova senha',
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Por favor, confirme a nova senha';
              }
              if (value != newPasswordController.text) {
                return 'As senhas não coincidem';
              }
              return null;
            },
          ),
          const SizedBox(height: 18),
          Center(
            child: GestureDetector(
              onTap: isLoading ? null : onResendCode,
              child: const Text(
                'Reenviar código',
                style: TextStyle(
                  color: AppColors.textYellowLink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          AppPrimaryButton(
            text: 'Salvar Nova Senha',
            isLoading: isLoading,
            onPressed: onSubmit,
          ),
        ],
      ),
    );
  }
}
