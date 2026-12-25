import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/notification_model.dart';

/// Card individual de notificação com ícone semântico por tipo e estado de leitura.
class NotificationTileCard extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;

  const NotificationTileCard({
    super.key,
    required this.notification,
    required this.onTap,
  });

  (IconData, Color, Color) _resolveVisuals() {
    return switch (notification.type.toUpperCase()) {
      'STATUS_CHANGED' => (
          Icons.sync_alt_rounded,
          const Color(0xFF1D4ED8),
          const Color(0xFFDBEAFE),
        ),
      'NEW_COMMENT' => (
          Icons.chat_bubble_outline_rounded,
          AppColors.primaryYellowDark,
          AppColors.primaryYellowSoft,
        ),
      'NEW_UPVOTE' => (
          Icons.thumb_up_alt_outlined,
          const Color(0xFF15803D),
          const Color(0xFFDCFCE7),
        ),
      _ => (
          Icons.notifications_none_rounded,
          AppColors.textDark,
          const Color(0xFFF3F4F6),
        ),
    };
  }

  String _formatRelativeTime(DateTime raw) {
    final dt = raw.toLocal();
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'agora';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min';
    if (diff.inHours < 24) return '${diff.inHours} h';
    if (diff.inDays < 7) return '${diff.inDays} d';
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    return '$dd/$mm';
  }

  @override
  Widget build(BuildContext context) {
    final (icon, fg, bg) = _resolveVisuals();
    final unread = !notification.isRead;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: unread ? AppColors.primaryYellowTint : Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: unread
                    ? AppColors.primaryYellow.withValues(alpha: 0.55)
                    : Colors.grey.shade200,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: fg, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: unread
                                    ? FontWeight.w800
                                    : FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatRelativeTime(notification.createdAt),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                          if (unread) ...[
                            const SizedBox(width: 6),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.primaryYellow,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notification.message,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF4B5563),
                          height: 1.35,
                        ),
                      ),
                      if (notification.issueId != null) ...[
                        const SizedBox(height: 6),
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Ver ocorrência',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryYellowDark,
                              ),
                            ),
                            SizedBox(width: 2),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: AppColors.primaryYellowDark,
                            ),
                          ],
                        ),
                      ],
                    ],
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
