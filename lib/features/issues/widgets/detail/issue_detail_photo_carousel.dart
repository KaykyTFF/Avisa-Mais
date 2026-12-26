import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../issue_image_view.dart';

/// Carrossel de fotos para a tela de detalhes da ocorrência.
/// Suporta swipe lateral, botões de navegação (úteis na Web) e contador `1/N`.
class IssueDetailPhotoCarousel extends StatefulWidget {
  final List<String> images;
  final Widget fallback;

  const IssueDetailPhotoCarousel({
    super.key,
    required this.images,
    required this.fallback,
  });

  @override
  State<IssueDetailPhotoCarousel> createState() =>
      _IssueDetailPhotoCarouselState();
}

class _IssueDetailPhotoCarouselState extends State<IssueDetailPhotoCarousel> {
  final PageController _controller = PageController();
  int _currentIndex = 0;

  @override
  void didUpdateWidget(covariant IssueDetailPhotoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_currentIndex >= widget.images.length && widget.images.isNotEmpty) {
      _currentIndex = 0;
      if (_controller.hasClients) _controller.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int target) {
    if (!_controller.hasClients) return;
    final clamped = target.clamp(0, widget.images.length - 1);
    _controller.animateToPage(
      clamped,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    if (images.isEmpty) return widget.fallback;
    if (images.length == 1) {
      return IssueImageView(imageUrl: images.first, fallback: widget.fallback);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: images.length,
          onPageChanged: (index) => setState(() => _currentIndex = index),
          itemBuilder: (_, index) => IssueImageView(
            imageUrl: images[index],
            fallback: widget.fallback,
          ),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: Container(
            key: const Key('issue_detail_photo_counter'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.60),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${_currentIndex + 1}/${images.length}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        if (_currentIndex > 0)
          Positioned(
            left: 10,
            top: 0,
            bottom: 0,
            child: Center(
              child: _CarouselArrowButton(
                key: const Key('issue_detail_prev_photo'),
                icon: Icons.chevron_left_rounded,
                onTap: () => _goTo(_currentIndex - 1),
              ),
            ),
          ),
        if (_currentIndex < images.length - 1)
          Positioned(
            right: 10,
            top: 0,
            bottom: 0,
            child: Center(
              child: _CarouselArrowButton(
                key: const Key('issue_detail_next_photo'),
                icon: Icons.chevron_right_rounded,
                onTap: () => _goTo(_currentIndex + 1),
              ),
            ),
          ),
        Positioned(
          left: 14,
          bottom: 16,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(images.length, (i) {
              final active = i == _currentIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(right: 5),
                width: active ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.primaryYellow
                      : Colors.white.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _CarouselArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CarouselArrowButton({
    super.key,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 22, color: Colors.white),
        ),
      ),
    );
  }
}
