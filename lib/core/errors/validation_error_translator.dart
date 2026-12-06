/// Traduz detalhes técnicos de validação (Pydantic/Django) e mensagens de domínio
/// da API para frases naturais em português, sem vazar caminhos internos.
abstract final class ValidationErrorTranslator {
  static final RegExp _minCharsPattern = RegExp(
    r'at least (\d+) character',
    caseSensitive: false,
  );
  static final RegExp _maxCharsPattern = RegExp(
    r'at most (\d+) character',
    caseSensitive: false,
  );

  static String? translateDetail(String rawDetail) {
    final trimmed = rawDetail.trim();
    if (trimmed.isEmpty) return null;

    final colonIndex = trimmed.indexOf(':');
    final hasFieldPrefix = colonIndex > 0 && !trimmed.startsWith('http');
    final rawField = hasFieldPrefix ? trimmed.substring(0, colonIndex) : '';
    final rawReason =
        hasFieldPrefix ? trimmed.substring(colonIndex + 1).trim() : trimmed;
    final fieldKey = _extractFieldKey(rawField, trimmed);
    final fieldLabel = _fieldLabel(fieldKey);
    final lowerReason = rawReason.toLowerCase();

    final domainHit = translateDomainMessage(rawReason);
    if (domainHit != null) return domainHit;

    if (lowerReason.contains('valid email') ||
        lowerReason.contains('must be an email')) {
      return 'Informe um endereço de e-mail válido.';
    }

    final minMatch = _minCharsPattern.firstMatch(lowerReason);
    if (minMatch != null || lowerReason.contains('too short')) {
      return _minLengthMessage(fieldKey, fieldLabel, minMatch?.group(1));
    }

    final maxMatch = _maxCharsPattern.firstMatch(lowerReason);
    if (maxMatch != null || lowerReason.contains('too long')) {
      final maxLen = maxMatch?.group(1);
      if (fieldLabel != null && maxLen != null) {
        return '$fieldLabel deve ter no máximo $maxLen caracteres.';
      }
      return 'Um dos campos ultrapassou o limite máximo de caracteres.';
    }

    if (lowerReason.contains('field required') ||
        lowerReason.contains('missing') ||
        lowerReason.contains('not an allowed value')) {
      return fieldLabel != null
          ? 'Preencha o campo $fieldLabel.'
          : 'Preencha todos os campos obrigatórios.';
    }

    if (lowerReason.contains('pattern')) {
      if (fieldKey == 'code') {
        return 'Digite os 6 números do código de verificação.';
      }
      return fieldLabel != null
          ? 'O formato informado em $fieldLabel é inválido.'
          : 'Um dos campos está com formato inválido.';
    }

    if (lowerReason.contains('uuid')) {
      return fieldLabel != null
          ? 'Selecione uma opção válida para $fieldLabel.'
          : 'O identificador informado é inválido.';
    }

    if (_looksLikePortuguese(rawReason)) {
      return rawReason;
    }

    return null;
  }

  static String? translateDomainMessage(String rawMessage) {
    final lower = rawMessage.trim().toLowerCase();
    if (lower.isEmpty) return null;

    if (lower.contains('email already exists') ||
        lower.contains('account with this email')) {
      return 'Já existe uma conta cadastrada com este e-mail.';
    }
    if (lower.contains('matricula already exists') ||
        lower.contains('account with this matricula')) {
      return 'Já existe uma conta cadastrada com esta matrícula.';
    }
    if (lower.contains('invalid email or password') ||
        lower.contains('invalid credentials')) {
      return 'E-mail ou senha inválidos.';
    }
    if (lower.contains('current password')) {
      return 'A senha atual informada está incorreta.';
    }
    if (lower.contains('otp') || lower.contains('verification code')) {
      return 'Código inválido ou expirado. Solicite um novo código.';
    }
    if (lower.contains('too common')) {
      return 'Escolha uma senha menos comum e mais segura.';
    }
    if (lower.contains('entirely numeric') ||
        lower.contains('only numbers')) {
      return 'A senha não pode conter apenas números.';
    }
    if (lower.contains('too similar')) {
      return 'A senha não pode ser muito parecida com seu nome ou e-mail.';
    }
    if (lower.contains('password') &&
        (lower.contains('letter') || lower.contains('digit'))) {
      return 'A senha deve conter letras e números.';
    }
    if (lower.contains('non-space characters')) {
      return 'Informe um nome válido com pelo menos 2 caracteres.';
    }
    if (lower.contains('campus not found')) {
      return 'O campus selecionado não foi encontrado.';
    }
    return null;
  }

  static String _minLengthMessage(
    String fieldKey,
    String? fieldLabel,
    String? minLen,
  ) {
    if (fieldKey == 'email') {
      return 'Informe um endereço de e-mail válido.';
    }
    if (fieldKey == 'code') {
      return 'Digite os ${minLen ?? '6'} números do código de verificação.';
    }
    if (fieldKey == 'password' ||
        fieldKey == 'newpassword' ||
        fieldKey == 'currentpassword') {
      final label = fieldLabel ?? 'A senha';
      return minLen != null
          ? '$label deve ter pelo menos $minLen caracteres.'
          : '$label é muito curta.';
    }
    if (fieldLabel != null && minLen != null) {
      return '$fieldLabel deve ter pelo menos $minLen caracteres.';
    }
    return 'Verifique os dados informados e tente novamente.';
  }

  static String _extractFieldKey(String rawField, String fullDetail) {
    if (rawField.isNotEmpty) {
      return rawField.trim().split('.').last.trim().toLowerCase();
    }
    final lower = fullDetail.toLowerCase();
    for (final key in const [
      'email',
      'newpassword',
      'currentpassword',
      'password',
      'name',
      'code',
      'matricula',
      'campusid',
      'title',
      'description',
    ]) {
      if (lower.startsWith(key)) return key;
    }
    return '';
  }

  static String? _fieldLabel(String fieldKey) {
    return switch (fieldKey) {
      'email' => 'E-mail',
      'password' => 'A senha',
      'newpassword' => 'A nova senha',
      'currentpassword' => 'A senha atual',
      'name' => 'O nome',
      'code' => 'O código de verificação',
      'matricula' => 'A matrícula',
      'campusid' => 'o campus',
      'title' => 'O título',
      'description' => 'A descrição',
      'sectorid' => 'o setor',
      _ => null,
    };
  }

  static bool _looksLikePortuguese(String text) {
    return RegExp(
      r'[áàâãéêíóôõúç]|\b(obrigatório|inválido|inválida|informe|digite|senha|e-mail|campo)\b',
      caseSensitive: false,
    ).hasMatch(text);
  }
}
