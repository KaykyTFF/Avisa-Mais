import 'package:flutter/material.dart';

import '../../../../widgets/app_text_field.dart';

class RegisterFormFields extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final bool obscurePassword;
  final bool obscureConfirmPassword;
  final VoidCallback onTogglePassword;
  final VoidCallback onToggleConfirmPassword;

  const RegisterFormFields({
    super.key,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.obscurePassword,
    required this.obscureConfirmPassword,
    required this.onTogglePassword,
    required this.onToggleConfirmPassword,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: 'Nome',
          controller: nameController,
          hintText: 'Digite seu nome completo',
          validator: (value) {
            if (value == null || value.trim().length < 2) {
              return 'Por favor, informe seu nome completo';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        AppTextField(
          label: 'E-mail',
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          hintText: 'Digite seu e-mail institucional ou pessoal',
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Por favor, informe seu e-mail';
            }
            if (!value.contains('@') || !value.contains('.')) {
              return 'Digite um e-mail válido';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        AppTextField(
          label: 'Senha',
          controller: passwordController,
          obscureText: obscurePassword,
          hintText: 'Mínimo de 8 caracteres (letras e números)',
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Por favor, digite uma senha';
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
          label: 'Confirmar Senha',
          controller: confirmPasswordController,
          obscureText: obscureConfirmPassword,
          hintText: 'Confirme sua senha',
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Por favor, confirme sua senha';
            }
            if (value != passwordController.text) {
              return 'As senhas não coincidem';
            }
            return null;
          },
          suffixIcon: IconButton(
            tooltip: obscureConfirmPassword
                ? 'Mostrar confirmação'
                : 'Ocultar confirmação',
            icon: Icon(
              obscureConfirmPassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: const Color(0xFF6B7280),
              size: 20,
            ),
            onPressed: onToggleConfirmPassword,
          ),
        ),
      ],
    );
  }
}
