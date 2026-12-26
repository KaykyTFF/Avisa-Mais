import 'package:flutter/material.dart';

import '../../../../widgets/photo_crop_editor_dialog.dart';

/// Abre o editor interativo 16:10 para enquadrar fotos de ocorrências.
Future<String?> showIssuePhotoEditorDialog(
  BuildContext context, {
  required String imageDataUri,
}) =>
    showPhotoCropEditorDialog(
      context,
      imageDataUri: imageDataUri,
      circularMask: false,
      aspectRatio: 16 / 10,
      title: 'Ajustar foto',
    );
