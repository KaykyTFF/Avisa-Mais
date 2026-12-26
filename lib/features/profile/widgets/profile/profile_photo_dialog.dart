import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

void showChangeProfilePhotoModal({
  required BuildContext context,
  required bool hasPhoto,
  required VoidCallback onPickFromGallery,
  required VoidCallback onPickFromCamera,
  VoidCallback? onAdjustCurrentPhoto,
  required VoidCallback onRemovePhoto,
}) {
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.cardBackground,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryYellowSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.add_a_photo_rounded,
                      size: 19,
                      color: AppColors.primaryYellow,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Foto de perfil',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.textMuted),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _ProfilePhotoOption(
                icon: Icons.photo_library_rounded,
                title: 'Escolher da galeria',
                subtitle: 'PNG, JPG ou WEBP (até 5 MB)',
                onTap: () {
                  Navigator.of(ctx).pop();
                  onPickFromGallery();
                },
              ),
              const SizedBox(height: 8),
              _ProfilePhotoOption(
                icon: Icons.camera_alt_rounded,
                title: 'Tirar foto agora',
                subtitle: 'Usar a câmera do dispositivo',
                onTap: () {
                  Navigator.of(ctx).pop();
                  onPickFromCamera();
                },
              ),
              if (hasPhoto) ...[
                if (onAdjustCurrentPhoto != null) ...[
                  const SizedBox(height: 8),
                  _ProfilePhotoOption(
                    icon: Icons.crop_rotate_rounded,
                    title: 'Ajustar foto atual',
                    subtitle: 'Enquadrar, dar zoom ou girar',
                    onTap: () {
                      Navigator.of(ctx).pop();
                      onAdjustCurrentPhoto();
                    },
                  ),
                ],
                const SizedBox(height: 8),
                _ProfilePhotoOption(
                  icon: Icons.delete_outline_rounded,
                  title: 'Remover foto atual',
                  subtitle: 'Voltar para o ícone padrão',
                  isDanger: true,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    onRemovePhoto();
                  },
                ),
              ],
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
                child: const Text('Cancelar', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ProfilePhotoOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isDanger;
  final VoidCallback onTap;

  const _ProfilePhotoOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.isDanger = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = isDanger ? AppColors.error : AppColors.textDark;
    final sub = isDanger ? AppColors.error.withValues(alpha: 0.75) : AppColors.textMuted;
    final iconColor = isDanger ? AppColors.error : AppColors.primaryYellow;
    return Material(
      color: isDanger ? AppColors.errorBg : AppColors.surfaceSubtle,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDanger ? AppColors.error.withValues(alpha: 0.35) : AppColors.borderLight,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isDanger ? Colors.white.withValues(alpha: 0.65) : AppColors.primaryYellowSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 19, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: fg)),
                    const SizedBox(height: 1),
                    Text(subtitle, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: sub)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: isDanger ? sub : AppColors.primaryYellow),
            ],
          ),
        ),
      ),
    );
  }
}
