import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/issue_model.dart';
import 'issue_photo_picker_parts.dart';

class IssuePhotoPicker extends StatefulWidget {
  final List<String> photoUrls;
  final int maxPhotos;
  final VoidCallback onPickCamera;
  final VoidCallback onPickGallery;
  final ValueChanged<int> onAdjustPhoto;
  final ValueChanged<int> onRemovePhoto;
  final ValueChanged<int> onSetCoverPhoto;

  const IssuePhotoPicker({
    super.key,
    required this.photoUrls,
    this.maxPhotos = IssueModel.maxPhotos,
    required this.onPickCamera,
    required this.onPickGallery,
    required this.onAdjustPhoto,
    required this.onRemovePhoto,
    required this.onSetCoverPhoto,
  });

  @override
  State<IssuePhotoPicker> createState() => _IssuePhotoPickerState();
}

class _IssuePhotoPickerState extends State<IssuePhotoPicker> {
  int _selectedIndex = 0;

  bool get _hasImages => widget.photoUrls.isNotEmpty;
  bool get _canAddMore => widget.photoUrls.length < widget.maxPhotos;

  int get _safeIndex =>
      widget.photoUrls.isEmpty ? 0 : _selectedIndex.clamp(0, widget.photoUrls.length - 1);

  void _openPicker(BuildContext context) {
    if (!_canAddMore) return;
    showIssuePhotoSourceDialog(
      context,
      remaining: widget.maxPhotos - widget.photoUrls.length,
      onPickCamera: widget.onPickCamera,
      onPickGallery: widget.onPickGallery,
    );
  }

  @override
  Widget build(BuildContext context) {
    final index = _safeIndex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Fotos (${widget.photoUrls.length}/${widget.maxPhotos})',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textWarmBrown,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _hasImages
                    ? 'Toque em Ajustar para enquadrar'
                    : 'Opcional • até ${widget.maxPhotos} fotos',
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textYellowLink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (!_hasImages)
          _buildEmptyPlaceholder(context)
        else ...[
          IssuePhotoPreview(
            imageUrl: widget.photoUrls[index],
            isCover: index == 0,
            onSetCover: () {
              widget.onSetCoverPhoto(index);
              setState(() => _selectedIndex = 0);
            },
            onAdjust: () => widget.onAdjustPhoto(index),
            onRemove: () {
              widget.onRemovePhoto(index);
              if (_selectedIndex >= widget.photoUrls.length - 1) {
                setState(() => _selectedIndex = 0);
              }
            },
          ),
          const SizedBox(height: 10),
          IssuePhotoThumbStrip(
            photoUrls: widget.photoUrls,
            selectedIndex: index,
            canAddMore: _canAddMore,
            onSelect: (i) => setState(() => _selectedIndex = i),
            onAddMore: () => _openPicker(context),
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyPlaceholder(BuildContext context) {
    return InkWell(
      key: const Key('add_issue_photo_button'),
      onTap: () => _openPicker(context),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 160,
        decoration: BoxDecoration(
          color: AppColors.primaryYellowTint,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.primaryYellow.withValues(alpha: 0.45),
            width: 1.2,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primaryYellowSoft,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primaryYellow.withValues(alpha: 0.45),
                  ),
                ),
                child: const Icon(
                  Icons.add_a_photo_rounded,
                  color: AppColors.textWarmBrown,
                  size: 26,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Adicionar fotos',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textWarmBrown,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Você pode adicionar até ${widget.maxPhotos} imagens',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textYellowLink,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
