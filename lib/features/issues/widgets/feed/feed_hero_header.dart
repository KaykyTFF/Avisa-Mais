import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_hero_header.dart';
import '../../../../widgets/app_logo.dart';
import 'feed_search_bar.dart';

/// Cabeçalho amarelo fixo (`SliverPersistentHeader`) da tela inicial.
///
/// Ao rolar para baixo, a saudação sobe suavemente e desaparece enquanto
/// a barra de busca desliza para logo abaixo da logo e do sininho, sem usar
/// `saveLayer`/`Opacity`, gradientes ou sombras dinâmicas por frame (evitando
/// travamentos e perda de contexto WebGL no navegador).
class FeedHeroHeader extends StatelessWidget {
  final String userName;
  final bool isSectorManager;
  final String? sectorDisplayName;
  final TextEditingController searchController;
  final bool isFilterOpen;
  final int activeFilterCount;
  final int unreadNotificationsCount;
  final int pendingModerationCount;
  final VoidCallback onToggleFilters;
  final VoidCallback onSearch;
  final VoidCallback onNotificationsTap;
  final VoidCallback? onModerationTap;

  const FeedHeroHeader({
    super.key,
    required this.userName,
    this.isSectorManager = false,
    this.sectorDisplayName,
    required this.searchController,
    required this.isFilterOpen,
    required this.activeFilterCount,
    this.unreadNotificationsCount = 0,
    this.pendingModerationCount = 0,
    required this.onToggleFilters,
    required this.onSearch,
    required this.onNotificationsTap,
    this.onModerationTap,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.4);

    return SliverPersistentHeader(
      pinned: true,
      delegate: _FeedHeroHeaderDelegate(
        userName: userName,
        isSectorManager: isSectorManager,
        sectorDisplayName: sectorDisplayName,
        searchController: searchController,
        isFilterOpen: isFilterOpen,
        activeFilterCount: activeFilterCount,
        unreadNotificationsCount: unreadNotificationsCount,
        pendingModerationCount: pendingModerationCount,
        topPadding: topPadding,
        textScale: textScale,
        onToggleFilters: onToggleFilters,
        onSearch: onSearch,
        onNotificationsTap: onNotificationsTap,
        onModerationTap: onModerationTap,
      ),
    );
  }
}

class _FeedHeroHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String userName;
  final bool isSectorManager;
  final String? sectorDisplayName;
  final TextEditingController searchController;
  final bool isFilterOpen;
  final int activeFilterCount;
  final int unreadNotificationsCount;
  final int pendingModerationCount;
  final double topPadding;
  final double textScale;
  final VoidCallback onToggleFilters;
  final VoidCallback onSearch;
  final VoidCallback onNotificationsTap;
  final VoidCallback? onModerationTap;

  const _FeedHeroHeaderDelegate({
    required this.userName,
    required this.isSectorManager,
    required this.sectorDisplayName,
    required this.searchController,
    required this.isFilterOpen,
    required this.activeFilterCount,
    required this.unreadNotificationsCount,
    required this.pendingModerationCount,
    required this.topPadding,
    required this.textScale,
    required this.onToggleFilters,
    required this.onSearch,
    required this.onNotificationsTap,
    this.onModerationTap,
  });

  static const double _searchOverlap = 26;
  static const double _topRowHeight = 46;
  static const double _searchBarHeight = 48;

  @override
  double get minExtent => topPadding + 124;

  @override
  double get maxExtent => topPadding + 144 + (58 * textScale);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = (maxExtent - minExtent).clamp(1.0, double.infinity);
    final progress = (shrinkOffset / range).clamp(0.0, 1.0);
    final greetingAlpha = (1.0 - (progress / 0.58)).clamp(0.0, 1.0);
    final greetingAreaTop =
        topPadding + 12 + _topRowHeight - (10.0 * progress);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Fundo sólido atrás dos cantos arredondados amarelos (sem shader de gradiente)
          const Positioned.fill(
            bottom: _searchOverlap,
            child: ColoredBox(color: AppColors.backgroundLight),
          ),
          // Corpo amarelo arredondado sem sombra dinâmica por frame
          const Positioned.fill(
            bottom: _searchOverlap,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.primaryYellow,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(AppRadius.xxl),
                ),
              ),
            ),
          ),
          // Saudação centralizada verticalmente entre o topo e a barra de busca
          if (greetingAlpha > 0.02)
            Positioned(
              top: greetingAreaTop,
              bottom: _searchBarHeight,
              left: 20,
              right: 20,
              child: IgnorePointer(
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.centerLeft,
                    minHeight: 0,
                    maxHeight: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isSectorManager
                              ? ((sectorDisplayName?.trim().isNotEmpty ?? false)
                                  ? sectorDisplayName!.trim()
                                  : userName)
                              : 'Olá, $userName!',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textWarmBrown.withValues(
                              alpha: greetingAlpha,
                            ),
                            letterSpacing: -0.4,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isSectorManager
                              ? 'Seja bem-vindo ao Avisa+IFPI.'
                              : 'Bem-vindo de volta ao Avisa + IFPI',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textYellowLink.withValues(
                              alpha: greetingAlpha,
                            ),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          // Linha superior fixa (Logo + Notificações) isolada em RepaintBoundary
          Positioned(
            top: topPadding + 12,
            left: 20,
            right: 20,
            height: _topRowHeight,
            child: RepaintBoundary(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const AppLogo(size: 46),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (onModerationTap != null) ...[
                        AppHeroModerationButton(
                          buttonKey: const Key('feed_moderation_button'),
                          pendingCount: pendingModerationCount,
                          onTap: onModerationTap,
                        ),
                        const SizedBox(width: 8),
                      ],
                      AppHeroNotificationButton(
                        buttonKey: const Key('feed_notifications_button'),
                        unreadCount: unreadNotificationsCount,
                        onTap: onNotificationsTap,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Barra de busca fixa isolada em RepaintBoundary (sem recompilar sombra ao rolar)
          Positioned(
            left: 20,
            right: 20,
            bottom: 0,
            child: RepaintBoundary(
              child: FeedSearchBar(
                controller: searchController,
                isFilterOpen: isFilterOpen,
                activeFilterCount: activeFilterCount,
                onToggleFilters: onToggleFilters,
                onSearch: onSearch,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _FeedHeroHeaderDelegate oldDelegate) {
    return oldDelegate.userName != userName ||
        oldDelegate.isSectorManager != isSectorManager ||
        oldDelegate.sectorDisplayName != sectorDisplayName ||
        oldDelegate.searchController != searchController ||
        oldDelegate.isFilterOpen != isFilterOpen ||
        oldDelegate.activeFilterCount != activeFilterCount ||
        oldDelegate.unreadNotificationsCount != unreadNotificationsCount ||
        oldDelegate.pendingModerationCount != pendingModerationCount ||
        (oldDelegate.onModerationTap == null) != (onModerationTap == null) ||
        oldDelegate.topPadding != topPadding ||
        oldDelegate.textScale != textScale;
  }
}
