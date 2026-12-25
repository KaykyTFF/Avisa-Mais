import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Renderiza imagens de ocorrências suportando `data:image/...;base64,...` e URLs HTTP(S).
class IssueImageView extends StatelessWidget {
  final String? imageUrl;
  final BoxFit fit;
  final Widget fallback;

  const IssueImageView({
    super.key,
    required this.imageUrl,
    required this.fallback,
    this.fit = BoxFit.cover,
  });

  static Uint8List? decodeDataUri(String? rawUrl) {
    if (rawUrl == null || !rawUrl.startsWith('data:image/')) return null;
    final commaIndex = rawUrl.indexOf(',');
    if (commaIndex <= 0 || commaIndex + 1 >= rawUrl.length) return null;
    try {
      return base64Decode(rawUrl.substring(commaIndex + 1));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return fallback;
    }

    final memoryBytes = decodeDataUri(trimmed);
    if (memoryBytes != null) {
      return Image.memory(
        memoryBytes,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return Image.network(
      trimmed,
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
