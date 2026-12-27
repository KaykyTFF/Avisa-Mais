import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../widgets/app_primary_button.dart';
import '../../../../widgets/app_text_field.dart';
import '../social_auth_buttons.dart';
import 'login_mode_switcher.dart';

class LoginForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool isSectorMode;
  final bool isLoading;
  final ValueChanged<bool> onModeChanged;
  final VoidCallback onTogglePassword;
  final VoidCallback onForgotPassword;
  final VoidCallback onSubmit;
  final VoidCallback onGuestLogin;
  final VoidCallback onOpenRegister;

  const LoginForm({
    super.key,
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.obscurePassword,
    this.isSectorMode = false,
    required this.isLoading,
    required this.onModeChanged,
    required this.onTogglePassword,
    required this.onForgotPassword,
    required this.onSubmit,
    required this.onGuestLogin,
    required this.onOpenRegister,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isSectorMode ? 'Acesso do Setor' : 'Bem-vindo(a)!',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: Color(0xFF111827),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isSectorMode
                ? 'Entre com o nome e a senha cadastrada do setor.'
                : 'Entre na sua conta para continuar.',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 18),
          LoginModeSwitcher(
            isSectorMode: isSectorMode,
            onModeChanged: onModeChanged,
          ),
          const SizedBox(height: 20),
          AppTextField(
            label: isSectorMode ? 'Setor ou e-mail institucional' : 'E-mail',
            controller: emailController,
            keyboardType: isSectorMode
                ? TextInputType.text
                : TextInputType.emailAddress,
            hintText: isSectorMode
                ? 'Ex.: Informática ou informatica@ifpi.edu.br'
                : 'Digite seu e-mail',
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return isSectorMode
                    ? 'Por favor, informe o nome ou e-mail do setor'
                    : 'Por favor, digite seu e-mail';
              }
              return null;
            },
          ),
          const SizedBox(height: 18),
          AppTextField(
            label: 'Senha',
            controller: passwordController,
            obscureText: obscurePassword,
            hintText: isSectorMode
                ? 'Digite a senha do setor'
                : 'Digite sua senha',
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Por favor, digite sua senha';
              }
              if (value.length < 4) {
                return 'A senha deve ter pelo menos 4 caracteres';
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
                size: 22,
              ),
              onPressed: onTogglePassword,
            ),
          ),
          const SizedBox(height: 10),
          if (!isSectorMode)
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: onForgotPassword,
                child: const Text(
                  'Esqueceu sua senha?',
                  style: TextStyle(
                    color: AppColors.textYellowLink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 22),
          AppPrimaryButton(
            text: isSectorMode ? 'Entrar como Setor' : 'Entrar',
            isLoading: isLoading,
            onPressed: onSubmit,
          ),
          if (isSectorMode) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primaryYellowTint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primaryYellow.withValues(alpha: 0.45),
                ),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 18,
                    color: AppColors.primaryYellowDark,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Acesso exclusivo para responsáveis de setor gerenciarem ocorrências, concluírem demandas e cadastrarem novas salas e setores do campus.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textDark,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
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
            const SizedBox(height: 18),
            Center(
              child: TextButton.icon(
                onPressed: onGuestLogin,
                icon: const Icon(
                  Icons.person_outline,
                  size: 20,
                  color: Color(0xFF6B7280),
                ),
                label: const Text(
                  'Acessar como Convidado',
                  style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Ainda não tem uma conta? ',
                  style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                GestureDetector(
                  onTap: onOpenRegister,
                  child: const Text(
                    'Cadastre-se',
                    style: TextStyle(
                      color: AppColors.textYellowLink,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
