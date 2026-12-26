import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../issue_image_view.dart';

/// Pop-up padronizado (card branco) para escolher a origem da foto (câmera/galeria).
void showIssuePhotoSourceDialog(
  BuildContext context, {
  required int remaining,
  required VoidCallback onPickCamera,
  required VoidCallback onPickGallery,
}) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.cardBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Row(
        children: [
          Icon(Icons.add_a_photo_rounded, color: AppColors.textYellowLink),
          SizedBox(width: 10),
          Flexible(
            child: Text(
              'Adicionar foto do problema',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: const CircleAvatar(
              backgroundColor: AppColors.primaryYellowSoft,
              child: Icon(Icons.camera_alt_rounded, color: AppColors.textYellowLink),
            ),
            title: const Text(
              'Tirar foto com a câmera',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
            ),
            onTap: () {
              Navigator.of(ctx).pop();
              onPickCamera();
            },
          ),
          const Divider(height: 1, color: AppColors.borderLight),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: const CircleAvatar(
              backgroundColor: AppColors.primaryYellowSoft,
              child: Icon(Icons.photo_library_rounded, color: AppColors.textYellowLink),
            ),
            title: Text(
              remaining > 1 ? 'Escolher da galeria (até $remaining)' : 'Escolher da galeria',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
            ),
            onTap: () {
              Navigator.of(ctx).pop();
              onPickGallery();
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted)),
        ),
      ],
    ),
  );
}

class IssuePhotoPreview extends StatelessWidget {
  final String imageUrl;
  final bool isCover;
  final VoidCallback onSetCover;
  final VoidCallback onAdjust;
  final VoidCallback onRemove;

  const IssuePhotoPreview({
    super.key,
    required this.imageUrl,
    required this.isCover,
    required this.onSetCover,
    required this.onAdjust,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 10,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primaryYellow, width: 1.8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              IssueImageView(
                imageUrl: imageUrl,
                fallback: const Center(
                  child: Icon(Icons.image_not_supported_outlined, size: 38, color: AppColors.textLight),
                ),
              ),
              Positioned(
                left: 10,
                top: 10,
                child: isCover
                    ? const _PreviewBadge(
                        label: 'Capa',
                        icon: Icons.star_rounded,
                        bgColor: AppColors.primaryYellow,
                      )
                    : _PreviewActionChip(
                        key: const Key('set_cover_issue_photo_button'),
                        label: 'Definir capa',
                        icon: Icons.star_outline_rounded,
                        onTap: onSetCover,
                      ),
              ),
              Positioned(
                right: 10,
                bottom: 10,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PreviewActionChip(
                      key: const Key('adjust_issue_photo_button'),
                      label: 'Ajustar',
                      icon: Icons.crop_rotate_rounded,
                      onTap: onAdjust,
                    ),
                    const SizedBox(width: 6),
                    _PreviewActionChip(
                      key: const Key('remove_issue_photo_button'),
                      label: 'Remover',
                      icon: Icons.delete_outline_rounded,
                      bgColor: Colors.redAccent.withValues(alpha: 0.85),
                      onTap: onRemove,
                    ),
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

class IssuePhotoThumbStrip extends StatelessWidget {
  final List<String> photoUrls;
  final int selectedIndex;
  final bool canAddMore;
  final ValueChanged<int> onSelect;
  final VoidCallback onAddMore;

  const IssuePhotoThumbStrip({
    super.key,
    required this.photoUrls,
    required this.selectedIndex,
    required this.canAddMore,
    required this.onSelect,
    required this.onAddMore,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photoUrls.length + (canAddMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          if (i == photoUrls.length) {
            return InkWell(
              key: const Key('add_more_issue_photo_button'),
              onTap: onAddMore,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.primaryYellowSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primaryYellow.withValues(alpha: 0.6)),
                ),
                child: const Icon(Icons.add_photo_alternate_outlined, color: AppColors.textWarmBrown, size: 24),
              ),
            );
          }
          final isSelected = i == selectedIndex;
          return GestureDetector(
            key: Key('issue_photo_thumb_$i'),
            onTap: () => onSelect(i),
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? AppColors.primaryYellow : AppColors.borderLight,
                  width: isSelected ? 2.2 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: IssueImageView(
                  imageUrl: photoUrls[i],
                  fallback: const ColoredBox(
                    color: AppColors.surfaceSubtle,
                    child: Icon(Icons.image_not_supported_outlined, size: 18, color: AppColors.textLight),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PreviewBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color bgColor;

  const _PreviewBadge({required this.label, required this.icon, required this.bgColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _PreviewActionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? bgColor;
  final VoidCallback onTap;

  const _PreviewActionChip({
    super.key,
    required this.label,
    required this.icon,
    this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor ?? Colors.black.withValues(alpha: 0.65),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: Colors.white),
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}
