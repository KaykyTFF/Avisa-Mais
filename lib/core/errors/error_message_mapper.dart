import 'app_exception.dart';
import 'validation_error_translator.dart';

/// Converte [AppException] em títulos e mensagens amigáveis em português.
///
/// Garante que stack traces, caminhos internos (`body.payload.*`), erros de
/// validação em inglês ou informações sensíveis nunca sejam expostos na UI.
abstract final class ErrorMessageMapper {
  static String toTitle(AppException exception) {
    if (exception.isNetworkError || exception.isTimeout) {
      return 'Sem conexão';
    }
    if (exception.isSessionExpired) {
      return 'Sessão expirada';
    }
    if (exception.isEmailNotVerified) {
      return 'Confirme seu e-mail';
    }
    if (exception.code == 'INVALID_CREDENTIALS') {
      return 'Dados incorretos';
    }
    if (exception.isValidationError || exception.code == 'BAD_REQUEST') {
      return 'Verifique os dados';
    }
    if (exception.code == 'ACTIVE_ISSUES_LIMIT_REACHED') {
      return 'Limite de ocorrências';
    }
    if (exception.isConflict) {
      return 'Cadastro já existente';
    }
    if (exception.isRateLimited) {
      return 'Aguarde um instante';
    }
    if (exception.isServerError) {
      return 'Erro no servidor';
    }
    return 'Não foi possível continuar';
  }

  static String toUserMessage(AppException exception) {
    if (exception.isValidationError) {
      if (exception.details.isNotEmpty) {
        final translated =
            ValidationErrorTranslator.translateDetail(exception.details.first);
        if (translated != null) return translated;
      }
      final fromMessage =
          ValidationErrorTranslator.translateDomainMessage(exception.message);
      return fromMessage ?? 'Verifique os dados informados e tente novamente.';
    }

    if (exception.isConflict) {
      final fromMessage =
          ValidationErrorTranslator.translateDomainMessage(exception.message);
      if (fromMessage != null) return fromMessage;
    }

    return switch (exception.code) {
      'NETWORK_ERROR' =>
        'Sem conexão com o servidor. Verifique sua internet e tente novamente.',
      'REQUEST_TIMEOUT' =>
        'A operação demorou mais que o esperado. Tente novamente em instantes.',
      'SESSION_EXPIRED' => 'Sua sessão expirou. Faça login novamente.',
      'EMAIL_NOT_VERIFIED' =>
        'Confirme o código enviado ao seu e-mail antes de entrar.',
      'INVALID_CREDENTIALS' => 'E-mail ou senha inválidos.',
      'INVALID_OTP' || 'OTP_INVALID' || 'OTP_EXPIRED' =>
        'Código inválido ou expirado. Solicite um novo código.',
      'WEAK_PASSWORD' =>
        'Escolha uma senha mais forte com pelo menos 8 caracteres, letras e números.',
      'UNAUTHORIZED' => 'Autenticação necessária. Faça login para continuar.',
      'FORBIDDEN' || 'INSUFFICIENT_PERMISSIONS' =>
        'Você não tem permissão para realizar esta ação.',
      'ISSUE_NOT_PENDING' =>
        'Apenas ocorrências pendentes podem ser editadas ou excluídas pelo autor.',
      'INVALID_STATUS_TRANSITION' =>
        'A ocorrência já se encontra no status informado.',
      'REOPEN_NOTE_REQUIRED' =>
        'Informe uma justificativa (mínimo 3 caracteres) para reabrir uma ocorrência resolvida.',
      'RESOURCE_NOT_FOUND' ||
      'NOT_FOUND' ||
      'ISSUE_NOT_FOUND' ||
      'COMMENT_NOT_FOUND' ||
      'CAMPUS_NOT_FOUND' ||
      'SECTOR_NOT_FOUND' =>
        'O conteúdo solicitado não foi encontrado.',
      'MEDIA_PICK_ERROR' =>
        'Não foi possível selecionar a imagem. Verifique as permissões e tente novamente.',
      'INVALID_IMAGE_FILE' =>
        'Formato de imagem inválido. Escolha um arquivo PNG, JPG ou WEBP.',
      'PAYLOAD_TOO_LARGE' =>
        'A imagem selecionada excede o limite máximo permitido de 5 MB.',
      'ACTIVE_ISSUES_LIMIT_REACHED' =>
        'Você atingiu o limite de 3 ocorrências ativas. Aguarde a resolução de alguma antes de publicar outra.',
      'CANNOT_REPORT_SELF' => 'Você não pode denunciar a própria conta.',
      'CANNOT_REPORT_OWN_CONTENT' =>
        'Você não pode denunciar conteúdo publicado por você.',
      'DESCRIPTION_REQUIRED' =>
        'Informe uma descrição com pelo menos 5 caracteres para o motivo Outro.',
      'TARGET_NOT_FOUND' =>
        'O conteúdo ou usuário denunciado não foi encontrado ou já foi removido.',
      'REPORT_ALREADY_OPEN' =>
        'Já existe uma denúncia sua em aberto para este conteúdo.',
      'REPORT_ALREADY_CLOSED' => 'Esta denúncia já foi finalizada.',
      'INVALID_MODERATION_ACTION' =>
        'A ação de moderação selecionada não é compatível com o status ou tipo do alvo.',
      'CANNOT_MODERATE_PRIVILEGED_USER' =>
        'Contas de equipe ou administradores não podem ser suspensas por moderação.',
      'RESOURCE_CONFLICT' || 'CONFLICT' =>
        'Já existe um registro com os dados informados.',
      'TOO_MANY_REQUESTS' =>
        'Muitas tentativas seguidas. Aguarde alguns instantes e tente novamente.',
      'SECURE_STORAGE_ERROR' =>
        'Não foi possível acessar as credenciais seguras do dispositivo.',
      'VALIDATION_ERROR' || 'BAD_REQUEST' =>
        'Verifique os dados informados e tente novamente.',
      'DEPENDENCY_UNAVAILABLE' || 'SERVICE_UNAVAILABLE' =>
        'O serviço está temporariamente indisponível. Tente novamente em breve.',
      _ => ValidationErrorTranslator.translateDomainMessage(exception.message) ??
          _fallbackByStatusCode(exception.statusCode),
    };
  }

  static String _fallbackByStatusCode(int statusCode) {
    if (statusCode == 401) {
      return 'Sua sessão não é válida. Faça login novamente.';
    }
    if (statusCode == 403) {
      return 'Você não tem permissão para realizar esta ação.';
    }
    if (statusCode == 404) {
      return 'O conteúdo solicitado não foi encontrado.';
    }
    if (statusCode == 409) {
      return 'Já existe um registro com os dados informados.';
    }
    if (statusCode == 429) {
      return 'Muitas tentativas seguidas. Aguarde alguns instantes e tente novamente.';
    }
    if (statusCode >= 500) {
      return 'Ocorreu um erro inesperado no servidor. Tente novamente mais tarde.';
    }
    return 'Não foi possível concluir a operação. Tente novamente.';
  }
}
