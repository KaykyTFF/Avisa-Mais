import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import 'app_logo.dart';

/// Cabeçalho amarelo arredondado compartilhado entre as telas do aplicativo,
/// com suporte a conteúdo interno e widget flutuante sobreposto à borda inferior.
class AppHeroHeader extends StatelessWidget {
  final Widget? trailing;
  final Widget? body;
  final Widget? floatingBottom;
  final double floatingOverlap;

  const AppHeroHeader({
    super.key,
    this.trailing,
    this.body,
    this.floatingBottom,
    this.floatingOverlap = 26,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final hasFloating = floatingBottom != null;

    return RepaintBoundary(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: ColoredBox(
          color: AppColors.backgroundLight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                bottom: hasFloating ? floatingOverlap : 0,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.primaryYellow,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(AppRadius.xxl),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  topPadding + 14,
                  20,
                  hasFloating ? 0 : 18,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const AppLogo(size: 46),
                        ?trailing,
                      ],
                    ),
                    if (body != null) ...[
                      const SizedBox(height: 14),
                      body!,
                    ],
                    if (floatingBottom != null) ...[
                      const SizedBox(height: 16),
                      floatingBottom!,
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botão circular de notificações usado no canto superior direito do [AppHeroHeader].
class AppHeroNotificationButton extends StatelessWidget {
  final int unreadCount;
  final VoidCallback? onTap;
  final Key? buttonKey;

  const AppHeroNotificationButton({
    super.key,
    this.unreadCount = 0,
    this.onTap,
    this.buttonKey,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: unreadCount > 0
          ? 'Notificações ($unreadCount não lidas)'
          : 'Notificações',
      child: Material(
        color: Colors.white.withValues(alpha: 0.24),
        shape: const CircleBorder(),
        child: InkWell(
          key: buttonKey,
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.white,
                  size: 24,
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primaryYellow,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão circular do Painel de Moderação exibido no topo da Home apenas para moderadores.
class AppHeroModerationButton extends StatelessWidget {
  final int pendingCount;
  final VoidCallback? onTap;
  final Key? buttonKey;

  const AppHeroModerationButton({
    super.key,
    this.pendingCount = 0,
    this.onTap,
    this.buttonKey,
  });

  @override
  Widget build(BuildContext context) {
    final badgeText = pendingCount > 99 ? '99+' : '$pendingCount';
    return Semantics(
      button: onTap != null,
      label: pendingCount > 0
          ? 'Painel de Moderação ($pendingCount denúncias pendentes)'
          : 'Painel de Moderação',
      child: Tooltip(
        message: 'Painel de Moderação',
        child: Material(
          color: Colors.white.withValues(alpha: 0.24),
          shape: const CircleBorder(),
          child: InkWell(
            key: buttonKey,
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    color: Colors.white,
                    size: 23,
                  ),
                  if (pendingCount > 0)
                    Positioned(
                      right: 2,
                      top: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        constraints: const BoxConstraints(minWidth: 18, minHeight: 16),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.primaryYellow, width: 1.2),
                        ),
                        child: Text(
                          badgeText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Linha de título padrão exibida logo abaixo do [AppHeroHeader], sobre o fundo
/// claro da página, com botão voltar e texto em cor escura (`AppColors.textDark`).
class AppPageTitleRow extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final Widget? trailing;

  const AppPageTitleRow({
    super.key,
    required this.title,
    required this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Voltar',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textDark,
            size: 20,
          ),
          splashRadius: 20,
          onPressed: onBack,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: AppColors.textDark,
              letterSpacing: -0.3,
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}
