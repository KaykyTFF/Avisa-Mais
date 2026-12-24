import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../issue_image_view.dart';

class IssuePhotoPicker extends StatelessWidget {
  final String? imageUrl;
  final VoidCallback onPickCamera;
  final VoidCallback onPickGallery;
  final VoidCallback onRemove;

  const IssuePhotoPicker({
    super.key,
    required this.imageUrl,
    required this.onPickCamera,
    required this.onPickGallery,
    required this.onRemove,
  });

  bool get _hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  void _openPickerModal(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Adicionar foto do problema',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 18),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primaryYellowSoft,
                  child: Icon(
                    Icons.camera_alt_rounded,
                    color: AppColors.primaryYellowDark,
                  ),
                ),
                title: const Text(
                  'Tirar foto com a câmera',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  onPickCamera();
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primaryYellowSoft,
                  child: Icon(
                    Icons.photo_library_rounded,
                    color: AppColors.primaryYellowDark,
                  ),
                ),
                title: const Text(
                  'Escolher da galeria',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  onPickGallery();
                },
              ),
              if (_hasImage)
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFEE2E2),
                    child: Icon(Icons.delete_outline, color: Colors.redAccent),
                  ),
                  title: const Text(
                    'Remover foto',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    onRemove();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openPickerModal(context),
      child: Container(
        height: 175,
        decoration: BoxDecoration(
          color: _hasImage ? AppColors.primaryYellowSoft : const Color(0xFFEFEFEF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _hasImage ? AppColors.primaryYellow : Colors.grey.shade300,
            width: _hasImage ? 2 : 1.2,
          ),
        ),
        child: _hasImage ? _buildImagePreview() : _buildEmptyPlaceholder(),
      ),
    );
  }

  Widget _buildImagePreview() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IssueImageView(
            imageUrl: imageUrl,
            fallback: _buildEmptyPlaceholder(),
          ),
          Positioned(
            right: 10,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit_rounded, size: 14, color: Colors.white),
                  SizedBox(width: 6),
                  Text(
                    'Alterar foto',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.add_a_photo_rounded,
              color: Colors.white,
              size: 34,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Adicionar foto',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}
