import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/error_feedback.dart';
import '../../../routes/app_router.dart';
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

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final ok = await _authViewModel.login(email, password);
    if (!mounted) return;

    if (ok) {
      final userName = _authViewModel.currentUser?.name.trim() ?? '';
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (route) => false,
        arguments: userName.isEmpty ? 'Usuário' : userName,
      );
      return;
    }

    final error = _authViewModel.error;
    if (error != null) {
      ErrorFeedback.showSnackBar(context, error);
      if (error.isEmailNotVerified) {
        unawaited(_authViewModel.resendEmailOtp(email));
        Navigator.of(context).pushNamed(
          AppRoutes.registerVerify,
          arguments: RegisterVerifyRouteArgs(email: email),
        );
      }
    }
  }

  Future<void> _handleGuestLogin() async {
    await _authViewModel.enterAsGuest();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (route) => false,
      arguments: 'Convidado',
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBackButton: false,
      child: ListenableBuilder(
        listenable: _authViewModel,
        builder: (context, _) => LoginForm(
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
