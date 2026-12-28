import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/campus_model.dart';
import '../../../../data/models/issue_model.dart';
import '../../../../data/models/sector_model.dart';
import '../../../../routes/app_routes.dart';
import '../../../../widgets/app_primary_button.dart';
import 'issue_photo_picker.dart';
import 'issue_sector_picker.dart';

/// Exibe confirmação temporária (3s) acima da barra inferior após publicar.
void showIssueCreatedSnackBar(
  BuildContext context, {
  required IssueModel created,
  ValueChanged<String>? onOpenIssue,
}) {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: AppColors.textDark,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      content: Row(
        children: [
          const Icon(Icons.check_circle, color: AppColors.primaryYellow),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Ocorrência criada com sucesso!',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: () {
              messenger.hideCurrentSnackBar();
              if (onOpenIssue != null) {
                onOpenIssue(created.id);
              } else {
                navigator.pushNamed(AppRoutes.issueDetail, arguments: created.id);
              }
            },
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryYellow,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text('VER', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    ),
  );
}

class CreateIssueForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final List<String> photoDataUris;
  final List<CampusModel> campuses;
  final List<SectorModel> sectors;
  final String? selectedCampusId;
  final SectorModel? selectedSector;
  final bool isLoadingCatalog;
  final bool isSubmitting;
  final VoidCallback onPickCamera;
  final VoidCallback onPickGallery;
  final ValueChanged<int> onAdjustPhoto;
  final ValueChanged<int> onRemovePhoto;
  final ValueChanged<int> onSetCoverPhoto;
  final ValueChanged<CampusModel> onCampusSelected;
  final ValueChanged<SectorModel> onSectorSelected;
  final VoidCallback onRetryCatalog;
  final VoidCallback onSubmit;

  const CreateIssueForm({
    super.key,
    required this.formKey,
    required this.titleController,
    required this.descriptionController,
    required this.photoDataUris,
    required this.campuses,
    required this.sectors,
    required this.selectedCampusId,
    required this.selectedSector,
    required this.isLoadingCatalog,
    required this.isSubmitting,
    required this.onPickCamera,
    required this.onPickGallery,
    required this.onAdjustPhoto,
    required this.onRemovePhoto,
    required this.onSetCoverPhoto,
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
          IssuePhotoPicker(
            photoUrls: photoDataUris,
            onPickCamera: onPickCamera,
            onPickGallery: onPickGallery,
            onAdjustPhoto: onAdjustPhoto,
            onRemovePhoto: onRemovePhoto,
            onSetCoverPhoto: onSetCoverPhoto,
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
      fillColor: AppColors.surfaceSubtle,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: AppColors.textYellowLink, size: 20)
          : null,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.borderLight),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.borderLight),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: AppColors.primaryYellow,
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
        fontSize: 13.5,
        fontWeight: FontWeight.w800,
        color: AppColors.textWarmBrown,
      ),
    );
  }
}
