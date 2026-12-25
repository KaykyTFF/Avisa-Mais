import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

enum AppNavTab {
  home,
  history,
  create,
  profile,
  notifications,
  none,
}

class AppBottomNavBar extends StatelessWidget {
  final AppNavTab currentTab;
  final VoidCallback onHomeTap;
  final VoidCallback? onHistoryTap;
  final VoidCallback onPlusTap;
  final VoidCallback onProfileTap;
  final VoidCallback? onNotificationsTap;
  final int unreadNotificationsCount;

  const AppBottomNavBar({
    super.key,
    required this.currentTab,
    required this.onHomeTap,
    this.onHistoryTap,
    required this.onPlusTap,
    required this.onProfileTap,
    this.onNotificationsTap,
    this.unreadNotificationsCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return SizedBox(
      height: 74 + bottomPadding,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // Barra de Fundo Amarela Padronizada (estende até o final da tela)
          Container(
            height: 60 + bottomPadding,
            padding: EdgeInsets.only(bottom: bottomPadding),
            decoration: const BoxDecoration(
              color: AppColors.primaryYellow,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(26),
                topRight: Radius.circular(26),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 10,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Bloco da Esquerda (Início e Histórico)
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Ícone Home
                      IconButton(
                        tooltip: 'Início',
                        icon: Icon(
                          currentTab == AppNavTab.home
                              ? Icons.home_rounded
                              : Icons.home_outlined,
                          color: Colors.white,
                          size: 28,
                        ),
                        onPressed: onHomeTap,
                      ),
                      // Ícone Histórico
                      IconButton(
                        tooltip: 'Histórico',
                        icon: const Icon(
                          Icons.history_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                        onPressed: onHistoryTap,
                      ),
                    ],
                  ),
                ),

                // Espaço central reservado para o botão + flutuante
                const SizedBox(width: 64),

                // Bloco da Direita (Perfil e Notificações)
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Ícone Perfil
                      IconButton(
                        tooltip: 'Perfil',
                        icon: Icon(
                          currentTab == AppNavTab.profile
                              ? Icons.account_circle
                              : Icons.account_circle_outlined,
                          color: Colors.white,
                          size: 28,
                        ),
                        onPressed: onProfileTap,
                      ),
                      // Ícone Notificações (com contador de não lidas)
                      IconButton(
                        tooltip: 'Notificações',
                        icon: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              currentTab == AppNavTab.notifications
                                  ? Icons.notifications_rounded
                                  : Icons.notifications_outlined,
                              color: Colors.white,
                              size: 28,
                            ),
                            if (unreadNotificationsCount > 0)
                              Positioned(
                                right: -4,
                                top: -3,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4.5,
                                    vertical: 1,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.primaryYellow,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Text(
                                    unreadNotificationsCount > 9
                                        ? '9+'
                                        : '$unreadNotificationsCount',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        onPressed: onNotificationsTap,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Botão Central Flutuante Padronizado (+)
          Positioned(
            top: 0,
            child: GestureDetector(
              onTap: onPlusTap,
              child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: AppColors.primaryYellow,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.65),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
