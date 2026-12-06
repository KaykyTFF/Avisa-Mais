import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/campus_model.dart';
import '../../../../widgets/app_text_field.dart';

class RegisterFormFields extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController matriculaController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final List<CampusModel> campuses;
  final String? selectedCampusId;
  final ValueChanged<String?> onCampusChanged;
  final bool obscurePassword;
  final bool obscureConfirmPassword;
  final VoidCallback onTogglePassword;
  final VoidCallback onToggleConfirmPassword;

  const RegisterFormFields({
    super.key,
    required this.nameController,
    required this.emailController,
    required this.matriculaController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.campuses,
    required this.selectedCampusId,
    required this.onCampusChanged,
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
          label: 'Matrícula (opcional)',
          controller: matriculaController,
          hintText: 'Ex.: 20261010001',
        ),
        if (campuses.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Campus (opcional)',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: selectedCampusId,
            isExpanded: true,
            decoration: InputDecoration(
              hintText: 'Selecione seu campus',
              filled: true,
              fillColor: AppColors.inputBackground,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            items: campuses
                .map(
                  (campus) => DropdownMenuItem<String>(
                    value: campus.id,
                    child: Text(
                      campus.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                )
                .toList(growable: false),
            onChanged: onCampusChanged,
          ),
        ],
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
