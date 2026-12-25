import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/campus_model.dart';
import '../../../../data/models/sector_model.dart';
import '../../../../widgets/app_primary_button.dart';
import 'issue_photo_picker.dart';
import 'issue_sector_picker.dart';

class CreateIssueForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final String? photoDataUri;
  final List<CampusModel> campuses;
  final List<SectorModel> sectors;
  final String? selectedCampusId;
  final SectorModel? selectedSector;
  final bool isLoadingCatalog;
  final bool isSubmitting;
  final VoidCallback onBack;
  final VoidCallback onPickCamera;
  final VoidCallback onPickGallery;
  final VoidCallback onRemovePhoto;
  final ValueChanged<CampusModel> onCampusSelected;
  final ValueChanged<SectorModel> onSectorSelected;
  final VoidCallback onRetryCatalog;
  final VoidCallback onSubmit;

  const CreateIssueForm({
    super.key,
    required this.formKey,
    required this.titleController,
    required this.descriptionController,
    required this.photoDataUri,
    required this.campuses,
    required this.sectors,
    required this.selectedCampusId,
    required this.selectedSector,
    required this.isLoadingCatalog,
    required this.isSubmitting,
    required this.onBack,
    required this.onPickCamera,
    required this.onPickGallery,
    required this.onRemovePhoto,
    required this.onCampusSelected,
    required this.onSectorSelected,
    required this.onRetryCatalog,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Voltar',
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.textDark,
                  size: 22,
                ),
                splashRadius: 20,
                onPressed: onBack,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Criar ocorrência',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textDark,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          IssuePhotoPicker(
            imageUrl: photoDataUri,
            onPickCamera: onPickCamera,
            onPickGallery: onPickGallery,
            onRemove: onRemovePhoto,
          ),
          const SizedBox(height: 20),
          const _FieldLabel('Título'),
          const SizedBox(height: 6),
          TextFormField(
            controller: titleController,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 14, color: AppColors.textDark),
            validator: (val) {
              if ((val?.trim() ?? '').length < 3) {
                return 'Digite um título com pelo menos 3 caracteres';
              }
              return null;
            },
            decoration: _inputDecoration(
              hintText: 'Digite o título...',
              prefixIcon: Icons.edit_note_rounded,
            ),
          ),
          const SizedBox(height: 16),
          const _FieldLabel('Campus e Setor'),
          const SizedBox(height: 6),
          IssueCampusSectorPicker(
            campuses: campuses,
            sectors: sectors,
            selectedCampusId: selectedCampusId,
            selectedSector: selectedSector,
            isLoading: isLoadingCatalog,
            onCampusSelected: onCampusSelected,
            onSectorSelected: onSectorSelected,
            onRetry: onRetryCatalog,
          ),
          const SizedBox(height: 16),
          const _FieldLabel('Descrição'),
          const SizedBox(height: 6),
          TextFormField(
            controller: descriptionController,
            maxLines: 3,
            style: const TextStyle(fontSize: 14, color: AppColors.textDark),
            decoration: _inputDecoration(hintText: 'Digite a descrição...'),
          ),
          const SizedBox(height: 24),
          AppPrimaryButton(
            text: 'CONFIRMAR',
            isLoading: isSubmitting,
            onPressed: isSubmitting ? null : onSubmit,
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    IconData? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 14),
      filled: true,
      fillColor: AppColors.inputBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: AppColors.textMuted, size: 20)
          : null,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: AppColors.inputBorderFocus,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.textDark,
      ),
    );
  }
}
