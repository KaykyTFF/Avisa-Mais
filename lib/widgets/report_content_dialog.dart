import 'package:flutter/material.dart';

import '../core/errors/app_exception.dart';
import '../core/errors/error_feedback.dart';
import '../core/theme/app_colors.dart';
import '../data/models/report_model.dart';

typedef SubmitContentReport = Future<ReportModel?> Function({
  required String targetType,
  required String targetId,
  required String reason,
  required String description,
});

/// Abre o diálogo de denúncia de ocorrência, comentário ou usuário (`/api/v1/reports`).
Future<bool> showCreateReportDialog(
  BuildContext context, {
  required String targetType,
  required String targetId,
  required String targetSummary,
  required SubmitContentReport onSubmit,
  required AppException? Function() getLastError,
}) async {
  final submitted = await showDialog<bool>(
    context: context,
    builder: (_) => _CreateReportDialog(
      targetType: targetType,
      targetId: targetId,
      targetSummary: targetSummary,
      onSubmit: onSubmit,
      getLastError: getLastError,
    ),
  );
  return submitted == true;
}

class _CreateReportDialog extends StatefulWidget {
  final String targetType;
  final String targetId;
  final String targetSummary;
  final SubmitContentReport onSubmit;
  final AppException? Function() getLastError;

  const _CreateReportDialog({
    required this.targetType,
    required this.targetId,
    required this.targetSummary,
    required this.onSubmit,
    required this.getLastError,
  });

  @override
  State<_CreateReportDialog> createState() => _CreateReportDialogState();
}

class _CreateReportDialogState extends State<_CreateReportDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _descriptionController = TextEditingController();
  String _reason = ReportReasonOption.all.first.code;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    final created = await widget.onSubmit(
      targetType: widget.targetType,
      targetId: widget.targetId,
      reason: _reason,
      description: _descriptionController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (created == null) {
      final err = widget.getLastError();
      if (err != null) ErrorFeedback.showSnackBar(context, err);
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isOther = _reason == 'OTHER';
    return AlertDialog(
      backgroundColor: AppColors.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Row(
        children: [
          Icon(Icons.flag_outlined, color: AppColors.error),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Denunciar conteúdo',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.targetSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Motivo da denúncia *',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _reason,
                isExpanded: true,
                decoration: _decoration(),
                items: ReportReasonOption.all
                    .map(
                      (opt) => DropdownMenuItem(
                        value: opt.code,
                        child: Text(opt.label, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(growable: false),
                onChanged: _isSubmitting
                    ? null
                    : (val) {
                        if (val != null) setState(() => _reason = val);
                      },
              ),
              const SizedBox(height: 14),
              Text(
                isOther ? 'Descrição *' : 'Detalhes adicionais (opcional)',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _descriptionController,
                enabled: !_isSubmitting,
                maxLines: 3,
                maxLength: 1000,
                decoration: _decoration(
                  hint: isOther
                      ? 'Explique o motivo (mínimo 5 caracteres)...'
                      : 'Adicione contexto para a equipe de moderação...',
                ),
                validator: (val) {
                  if (isOther && (val?.trim().length ?? 0) < 5) {
                    return 'Informe ao menos 5 caracteres para o motivo Outro.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Enviar denúncia'),
        ),
      ],
    );
  }

  InputDecoration _decoration({String? hint}) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.surfaceSubtle,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
      );
}
