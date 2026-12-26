import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/theme/app_colors.dart';
import '../issue_image_view.dart';

/// Abre o editor interativo para enquadrar (mover, dar zoom e girar) a foto
/// antes de anexá-la à ocorrência. Funciona em Web, Mobile e Desktop.
Future<String?> showIssuePhotoEditorDialog(
  BuildContext context, {
  required String imageDataUri,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _IssuePhotoEditorDialog(imageDataUri: imageDataUri),
  );
}

class _IssuePhotoEditorDialog extends StatefulWidget {
  final String imageDataUri;
  const _IssuePhotoEditorDialog({required this.imageDataUri});

  @override
  State<_IssuePhotoEditorDialog> createState() => _IssuePhotoEditorDialogState();
}

class _IssuePhotoEditorDialogState extends State<_IssuePhotoEditorDialog> {
  final GlobalKey _cropBoundaryKey = GlobalKey();
  final TransformationController _transformController = TransformationController();

  int _quarterTurns = 0;
  double _zoom = 1.0;
  bool _hasMoved = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  bool get _hasAdjustments => _quarterTurns % 4 != 0 || _zoom > 1.01 || _hasMoved;

  void _setZoom(double nextZoom) {
    final clamped = nextZoom.clamp(1.0, 4.0);
    final current = _transformController.value;
    final next = Matrix4.identity()
      ..setEntry(0, 0, clamped)
      ..setEntry(1, 1, clamped)
      ..setEntry(0, 3, current.storage[12])
      ..setEntry(1, 3, current.storage[13]);
    setState(() {
      _zoom = clamped;
      _transformController.value = next;
    });
  }

  void _rotate(int delta) => setState(() => _quarterTurns = (_quarterTurns + delta) % 4);

  void _reset() {
    setState(() {
      _quarterTurns = 0;
      _zoom = 1.0;
      _hasMoved = false;
      _transformController.value = Matrix4.identity();
    });
  }

  Future<void> _applyAdjustment() async {
    if (_isSaving) return;
    if (!_hasAdjustments) {
      Navigator.of(context).pop(widget.imageDataUri);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final renderObj = _cropBoundaryKey.currentContext?.findRenderObject();
      if (renderObj is! RenderRepaintBoundary) {
        if (mounted) Navigator.of(context).pop(widget.imageDataUri);
        return;
      }
      final image = await renderObj.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (!mounted) return;
      if (byteData == null) {
        Navigator.of(context).pop(widget.imageDataUri);
        return;
      }
      final encoded = 'data:image/png;base64,${base64Encode(byteData.buffer.asUint8List())}';
      Navigator.of(context).pop(encoded);
    } catch (_) {
      if (mounted) Navigator.of(context).pop(widget.imageDataUri);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.cardBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 16, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: AppColors.primaryYellowSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.crop_rotate_rounded, size: 18, color: AppColors.textWarmBrown),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Ajustar foto',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textWarmBrown),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Arraste, dê zoom ou gire para enquadrar o problema.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      key: _cropBoundaryKey,
                      child: ColoredBox(
                        color: AppColors.textDark,
                        child: InteractiveViewer(
                          transformationController: _transformController,
                          minScale: 1.0,
                          maxScale: 4.0,
                          boundaryMargin: const EdgeInsets.all(80),
                          onInteractionUpdate: (_) {
                            final scale = _transformController.value.getMaxScaleOnAxis();
                            setState(() {
                              _zoom = scale.clamp(1.0, 4.0);
                              _hasMoved = true;
                            });
                          },
                          child: Center(
                            child: RotatedBox(
                              quarterTurns: _quarterTurns,
                              child: IssueImageView(
                                imageUrl: widget.imageDataUri,
                                fit: BoxFit.cover,
                                fallback: const Center(
                                  child: Icon(Icons.image_not_supported_outlined, color: Colors.white54, size: 40),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const IgnorePointer(child: CustomPaint(painter: _CropGridPainter())),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.zoom_out_rounded, size: 18, color: AppColors.textMuted),
                Expanded(
                  child: Slider(
                    value: _zoom.clamp(1.0, 4.0),
                    min: 1.0,
                    max: 4.0,
                    activeColor: AppColors.primaryYellow,
                    inactiveColor: AppColors.borderLight,
                    onChanged: _isSaving ? null : _setZoom,
                  ),
                ),
                const Icon(Icons.zoom_in_rounded, size: 18, color: AppColors.textMuted),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                _EditorToolButton(
                  tooltip: 'Girar à esquerda',
                  icon: Icons.rotate_left_rounded,
                  label: 'Girar',
                  onTap: _isSaving ? null : () => _rotate(-1),
                ),
                _EditorToolButton(
                  tooltip: 'Girar à direita',
                  icon: Icons.rotate_right_rounded,
                  label: '90°',
                  onTap: _isSaving ? null : () => _rotate(1),
                ),
                _EditorToolButton(
                  tooltip: 'Resetar ajuste',
                  icon: Icons.refresh_rounded,
                  label: 'Resetar',
                  onTap: _isSaving ? null : _reset,
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted)),
        ),
        ElevatedButton(
          key: const Key('apply_photo_adjustment_button'),
          onPressed: _isSaving ? null : _applyAdjustment,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryYellow,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Text(_isSaving ? 'Aplicando...' : 'Aplicar', style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}

class _EditorToolButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _EditorToolButton({
    required this.tooltip,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16, color: AppColors.textWarmBrown),
        label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textWarmBrown)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: AppColors.primaryYellow.withValues(alpha: 0.5)),
          backgroundColor: AppColors.primaryYellowTint,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          visualDensity: VisualDensity.compact,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

class _CropGridPainter extends CustomPainter {
  const _CropGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 0.9;
    for (var i = 1; i <= 2; i++) {
      final dx = size.width * (i / 3);
      final dy = size.height * (i / 3);
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), paint);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
