import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

Future<void> showEditProfileNameDialog({
  required BuildContext context,
  required String currentName,
  required ValueChanged<String> onSave,
}) async {
  final textController = TextEditingController(text: currentName);
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Editar Nome',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      content: TextField(
        controller: textController,
        decoration: InputDecoration(
          labelText: 'Nome completo',
          filled: true,
          fillColor: AppColors.inputBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: () {
            final updated = textController.text.trim();
            if (updated.length >= 2) {
              Navigator.of(ctx).pop();
              onSave(updated);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryYellow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Salvar',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
  textController.dispose();
}

Future<void> showAvatarUrlDialog({
  required BuildContext context,
  required ValueChanged<String> onSaveUrl,
}) async {
  final urlController = TextEditingController();
  String? validationMessage;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Usar Link de Imagem',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: urlController,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: 'Endereço web da imagem',
            hintText: 'Cole o link direto da foto',
            errorText: validationMessage,
            filled: true,
            fillColor: AppColors.inputBackground,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              final raw = urlController.text.trim();
              final uri = Uri.tryParse(raw);
              final isValid = uri != null &&
                  (uri.scheme == 'http' || uri.scheme == 'https') &&
                  uri.host.isNotEmpty;
              if (!isValid) {
                setDialogState(
                  () => validationMessage = 'Informe um endereço válido.',
                );
                return;
              }
              Navigator.of(ctx).pop();
              onSaveUrl(raw);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryYellow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Aplicar Foto',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    ),
  );
  urlController.dispose();
}

void showChangeProfilePhotoModal({
  required BuildContext context,
  required bool hasPhoto,
  required VoidCallback onPickFromGallery,
  required VoidCallback onPickFromCamera,
  required VoidCallback onEnterImageUrl,
  required VoidCallback onRemovePhoto,
}) {
  showModalBottomSheet<void>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                'Alterar foto de perfil',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ),
            const SizedBox(height: 14),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.primaryYellowSoft,
                child: Icon(
                  Icons.photo_library_rounded,
                  color: AppColors.primaryYellowDark,
                ),
              ),
              title: const Text(
                'Escolher do dispositivo / galeria',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'PNG, JPG ou WEBP (até 5 MB)',
                style: TextStyle(fontSize: 12),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                onPickFromGallery();
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.primaryYellowSoft,
                child: Icon(
                  Icons.camera_alt_rounded,
                  color: AppColors.primaryYellowDark,
                ),
              ),
              title: const Text(
                'Tirar foto agora',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                onPickFromCamera();
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.primaryYellowSoft,
                child: Icon(
                  Icons.link_rounded,
                  color: AppColors.primaryYellowDark,
                ),
              ),
              title: const Text(
                'Usar link de imagem',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                onEnterImageUrl();
              },
            ),
            if (hasPhoto)
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFEE2E2),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.redAccent,
                  ),
                ),
                title: const Text(
                  'Remover foto atual',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.redAccent,
                  ),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  onRemovePhoto();
                },
              ),
          ],
        ),
      ),
    ),
  );
}
