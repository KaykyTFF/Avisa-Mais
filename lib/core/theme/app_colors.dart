import 'package:flutter/material.dart';

/// Paleta oficial de cores do aplicativo Avisa Mais (A+ IFPI).
abstract final class AppColors {
  // Cores principais derivadas do amarelo base da tela de login (#ECC013)
  static const Color primaryYellow = Color(0xFFECC013);
  static const Color primaryYellowDark = Color(0xFFA68405);
  static const Color primaryYellowLight = Color(0xFFF3CE3A);
  static const Color primaryYellowSoft = Color(0xFFFEF8DC);
  static const Color primaryYellowTint = Color(0xFFFFFCEB);
  static const Color accentGold = Color(0xFFD9AE0B);

  // Fundos
  static const Color backgroundLight = Color(0xFFF1F3F5);
  static const Color backgroundGray = Color(0xFFF0F2F5);
  static const Color cardBackground = Colors.white;
  static const Color inputBackground = Color(0xFFF3F4F6);

  // Textos
  static const Color textDark = Color(0xFF1E2229);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textLight = Color(0xFF9CA3AF);
  static const Color textYellowLink = Color(0xFF967700);

  // Bordas e divisores
  static const Color borderLight = Color(0xFFE5E7EB);
  static const Color inputBorderFocus = primaryYellow;

  // Status de ocorrências
  static const Color statusResolved = Color(0xFF059669);
  static const Color statusResolvedBg = Color(0xFFD1FAE5);
  static const Color statusPending = Color(0xFFD97706);
  static const Color statusPendingBg = Color(0xFFFEF3C7);
  static const Color statusInProgress = Color(0xFF2563EB);
  static const Color statusInProgressBg = Color(0xFFDBEAFE);

  // Feedback semântico
  static const Color error = Color(0xFFDC2626);
  static const Color errorBg = Color(0xFFFEE2E2);
}
