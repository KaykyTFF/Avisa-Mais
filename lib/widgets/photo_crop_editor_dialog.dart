import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../core/theme/app_colors.dart';

/// Editor interativo reutilizável (Web, Mobile e Desktop) para arrastar, dar zoom
/// e girar imagens antes de salvar (suporta recorte retangular 16:10 ou circular 1:1).
Future<String?> showPhotoCropEditorDialog(
  BuildContext context, {
  required String imageDataUri,
  bool circularMask = false,
  double aspectRatio = 16 / 10,
  String title = 'Ajustar foto',
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _PhotoCropEditorDialog(
      imageDataUri: imageDataUri,
      circularMask: circularMask,
      aspectRatio: aspectRatio,
      title: title,
    ),
  );
}

class _PhotoCropEditorDialog extends StatefulWidget {
  final String imageDataUri;
  final bool circularMask;
  final double aspectRatio;
  final String title;

  const _PhotoCropEditorDialog({
    required this.imageDataUri,
    required this.circularMask,
    required this.aspectRatio,
    required this.title,
  });

  @override
  State<_PhotoCropEditorDialog> createState() => _PhotoCropEditorDialogState();
}

class _PhotoCropEditorDialogState extends State<_PhotoCropEditorDialog> {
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

  Widget _buildImage() {
    final raw = widget.imageDataUri.trim();
    const fallback = Center(
      child: Icon(Icons.image_not_supported_outlined, color: Colors.white54, size: 40),
    );
    if (raw.startsWith('data:image/')) {
      final comma = raw.indexOf(',');
      if (comma > 0 && comma < raw.length - 1) {
        try {
          final Uint8List bytes = base64Decode(raw.substring(comma + 1));
          return Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => fallback);
        } catch (_) {
          return fallback;
        }
      }
    }
    return Image.network(raw, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.cardBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 16, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(color: AppColors.primaryYellowSoft, shape: BoxShape.circle),
            child: const Icon(Icons.crop_rotate_rounded, size: 18, color: AppColors.primaryYellow),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(widget.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textDark)),
          ),
        ],
      ),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Arraste, dê zoom ou gire para enquadrar a imagem.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: widget.circularMask ? 240 : 360),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(widget.circularMask ? 120 : 18),
                  child: AspectRatio(
                    aspectRatio: widget.aspectRatio,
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
                                  child: _buildImage(),
                                ),
                              ),
                            ),
                          ),
                        ),
                        IgnorePointer(
                          child: CustomPaint(painter: _CropOverlayPainter(circular: widget.circularMask)),
                        ),
                      ],
                    ),
                  ),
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
                _ToolButton(icon: Icons.rotate_left_rounded, label: 'Girar', onTap: _isSaving ? null : () => _rotate(-1)),
                _ToolButton(icon: Icons.rotate_right_rounded, label: '90°', onTap: _isSaving ? null : () => _rotate(1)),
                _ToolButton(icon: Icons.refresh_rounded, label: 'Resetar', onTap: _isSaving ? null : _reset),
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

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _ToolButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16, color: AppColors.primaryYellow),
      label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textDark)),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: AppColors.borderLight),
        backgroundColor: AppColors.surfaceSubtle,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _CropOverlayPainter extends CustomPainter {
  final bool circular;
  const _CropOverlayPainter({required this.circular});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = circular ? 2.0 : 0.9;
    if (circular) {
      canvas.drawCircle(size.center(Offset.zero), (size.shortestSide / 2) - 1, paint);
      return;
    }
    for (var i = 1; i <= 2; i++) {
      final dx = size.width * (i / 3);
      final dy = size.height * (i / 3);
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), paint);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CropOverlayPainter oldDelegate) => oldDelegate.circular != circular;
}
