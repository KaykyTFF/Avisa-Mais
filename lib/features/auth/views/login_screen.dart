import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/error_feedback.dart';
import '../../../routes/app_routes.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/login/login_form.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authViewModel = AppDependencies.instance.authViewModel;

  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final userEmail = _emailController.text.trim();
    final ok = await _authViewModel.login(userEmail, _passwordController.text);
    if (!mounted) return;

    if (!ok) {
      final error = _authViewModel.error;
      if (error != null) ErrorFeedback.showSnackBar(context, error);
      return;
    }

    final displayName = _authViewModel.currentUser?.name.trim();
    final fallbackName =
        userEmail.contains('@') ? userEmail.split('@').first : userEmail;
    final resolvedName = (displayName != null && displayName.isNotEmpty)
        ? displayName
        : (fallbackName.isEmpty ? 'Usuário' : fallbackName);

    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (route) => false,
      arguments: resolvedName,
    );
  }

  void _handleGuestLogin() {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (route) => false,
      arguments: 'Convidado',
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _authViewModel,
      builder: (context, _) => AuthScaffold(
        showBackButton: false,
        child: LoginForm(
          formKey: _formKey,
          emailController: _emailController,
          passwordController: _passwordController,
          obscurePassword: _obscurePassword,
          isLoading: _authViewModel.isLoading,
          onTogglePassword: () =>
              setState(() => _obscurePassword = !_obscurePassword),
          onForgotPassword: () =>
              Navigator.of(context).pushNamed(AppRoutes.resetPassword),
          onSubmit: _handleLogin,
          onGuestLogin: _handleGuestLogin,
          onOpenRegister: () =>
              Navigator.of(context).pushNamed(AppRoutes.register),
        ),
      ),
    );
  }
}
