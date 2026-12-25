import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_logo.dart';

/// Cabeçalho amarelo arredondado da tela inicial com logo, botão de notificações,
/// saudação do usuário e barra de busca flutuante sobreposta à borda inferior.
class FeedHeroHeader extends StatelessWidget {
  final String userName;
  final TextEditingController searchController;
  final bool isFilterOpen;
  final int activeFilterCount;
  final int unreadNotificationsCount;
  final VoidCallback onToggleFilters;
  final VoidCallback onSearch;
  final VoidCallback onNotificationsTap;

  const FeedHeroHeader({
    super.key,
    required this.userName,
    required this.searchController,
    required this.isFilterOpen,
    required this.activeFilterCount,
    this.unreadNotificationsCount = 0,
    required this.onToggleFilters,
    required this.onSearch,
    required this.onNotificationsTap,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            bottom: 26,
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.primaryYellow,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(AppRadius.xxl),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, topPadding + 14, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const AppLogo(size: 46),
                    _NotificationButton(
                      unreadCount: unreadNotificationsCount,
                      onTap: onNotificationsTap,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Olá, $userName!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.4,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Bem-vindo de volta ao Avisa + IFPI',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.92),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 18),
                _FloatingSearchBar(
                  controller: searchController,
                  isFilterOpen: isFilterOpen,
                  activeFilterCount: activeFilterCount,
                  onToggleFilters: onToggleFilters,
                  onSearch: onSearch,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onTap;

  const _NotificationButton({
    required this.unreadCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: unreadCount > 0
          ? 'Notificações ($unreadCount não lidas)'
          : 'Notificações',
      child: Material(
        color: Colors.white.withValues(alpha: 0.24),
        shape: const CircleBorder(),
        child: InkWell(
          key: const Key('feed_notifications_button'),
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
                  color: AppColors.textDark,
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

class _FloatingSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isFilterOpen;
  final int activeFilterCount;
  final VoidCallback onToggleFilters;
  final VoidCallback onSearch;

  const _FloatingSearchBar({
    required this.controller,
    required this.isFilterOpen,
    required this.activeFilterCount,
    required this.onToggleFilters,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    final highlightFilter = isFilterOpen || activeFilterCount > 0;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.xxl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(
          color: isFilterOpen ? AppColors.primaryYellow : AppColors.borderLight,
          width: isFilterOpen ? 1.4 : 1,
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Pesquisar',
            icon: const Icon(
              Icons.search_rounded,
              color: AppColors.textMuted,
              size: 22,
            ),
            splashRadius: 20,
            onPressed: onSearch,
          ),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSearch(),
              style: const TextStyle(fontSize: 14, color: AppColors.textDark),
              decoration: const InputDecoration(
                hintText: 'Buscar por setor ou problema...',
                hintStyle: TextStyle(
                  color: AppColors.textLight,
                  fontSize: 13.5,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                key: const Key('feed_filter_button'),
                tooltip: isFilterOpen ? 'Fechar filtros' : 'Abrir filtros',
                icon: Icon(
                  Icons.tune_rounded,
                  color: highlightFilter
                      ? AppColors.primaryYellowDark
                      : AppColors.textMuted,
                  size: 22,
                ),
                splashRadius: 20,
                onPressed: onToggleFilters,
              ),
              if (activeFilterCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryYellow,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$activeFilterCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
