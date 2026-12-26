import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

export 'profile_photo_dialog.dart';

Future<void> showEditProfileNameDialog({
  required BuildContext context,
  required String currentName,
  required ValueChanged<String> onSave,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _EditProfileNameDialog(
      currentName: currentName,
      onSave: onSave,
    ),
  );
}

class _EditProfileNameDialog extends StatefulWidget {
  final String currentName;
  final ValueChanged<String> onSave;

  const _EditProfileNameDialog({
    required this.currentName,
    required this.onSave,
  });

  @override
  State<_EditProfileNameDialog> createState() => _EditProfileNameDialogState();
}

class _EditProfileNameDialogState extends State<_EditProfileNameDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final updated = _controller.text.trim();
    if (updated.length < 2) {
      setState(() => _errorText = 'Informe pelo menos 2 caracteres.');
      return;
    }
    Navigator.of(context).pop();
    widget.onSave(updated);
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
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: AppColors.primaryYellowSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.edit_rounded, size: 18, color: AppColors.primaryYellow),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Editar nome',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textDark),
            ),
          ),
        ],
      ),
      content: TextField(
        key: const Key('edit_profile_name_input'),
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: 'Nome completo',
          errorText: _errorText,
          filled: true,
          fillColor: AppColors.surfaceSubtle,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.borderLight),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.primaryYellow, width: 1.5),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted)),
        ),
        ElevatedButton(
          key: const Key('save_profile_name_button'),
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryYellow,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: const Text('Salvar', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}

Future<void> showAvatarUrlDialog({
  required BuildContext context,
  required ValueChanged<String> onSaveUrl,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _AvatarUrlDialog(onSaveUrl: onSaveUrl),
  );
}

class _AvatarUrlDialog extends StatefulWidget {
  final ValueChanged<String> onSaveUrl;
  const _AvatarUrlDialog({required this.onSaveUrl});

  @override
  State<_AvatarUrlDialog> createState() => _AvatarUrlDialogState();
}

class _AvatarUrlDialogState extends State<_AvatarUrlDialog> {
  final _urlController = TextEditingController();
  String? _validationMessage;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _submit() {
    final raw = _urlController.text.trim();
    final uri = Uri.tryParse(raw);
    final isValid = uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    if (!isValid) {
      setState(() => _validationMessage = 'Informe um endereço http(s) válido.');
      return;
    }
    Navigator.of(context).pop();
    widget.onSaveUrl(raw);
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
      title: const Text(
        'Usar link de imagem',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textDark),
      ),
      content: TextField(
        controller: _urlController,
        keyboardType: TextInputType.url,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: 'Endereço web da imagem',
          hintText: 'Cole o link direto da foto',
          errorText: _validationMessage,
          filled: true,
          fillColor: AppColors.surfaceSubtle,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.borderLight),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.primaryYellow, width: 1.5),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar', style: TextStyle(color: AppColors.textMuted)),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryYellow,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: const Text('Aplicar', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}
