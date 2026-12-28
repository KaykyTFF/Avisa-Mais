import 'package:flutter/material.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/error_feedback.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/report_model.dart';

typedef ModerateReportSubmit = Future<ReportModel?> Function({
  required String reportId,
  required String status,
  required String action,
  required String note,
});

/// Abre o diálogo de decisão de moderação para uma denúncia aberta/em análise.
Future<bool> showModerateReportDialog(
  BuildContext context, {
  required ReportModel report,
  required ModerateReportSubmit onSubmit,
  required AppException? Function() getLastError,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _ModerateReportDialog(
      report: report,
      onSubmit: onSubmit,
      getLastError: getLastError,
    ),
  );
  return result == true;
}

class _ModerateReportDialog extends StatefulWidget {
  final ReportModel report;
  final ModerateReportSubmit onSubmit;
  final AppException? Function() getLastError;

  const _ModerateReportDialog({
    required this.report,
    required this.onSubmit,
    required this.getLastError,
  });

  @override
  State<_ModerateReportDialog> createState() => _ModerateReportDialogState();
}

class _ModerateReportDialogState extends State<_ModerateReportDialog> {
  final TextEditingController _noteController = TextEditingController();
  late String _status;
  String _action = 'NONE';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _status = widget.report.isInReview ? 'RESOLVED' : 'IN_REVIEW';
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  List<(String, String)> get _allowedActions {
    if (_status != 'RESOLVED') return const [('NONE', 'Nenhuma ação')];
    if (widget.report.targetType == 'USER') {
      return const [
        ('NONE', 'Nenhuma ação (apenas registrar)'),
        ('SUSPEND_USER', 'Suspender conta do usuário'),
      ];
    }
    return const [
      ('NONE', 'Nenhuma ação (manter conteúdo)'),
      ('REMOVE_CONTENT', 'Remover conteúdo denunciado'),
    ];
  }

  Future<void> _handleConfirm() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final updated = await widget.onSubmit(
      reportId: widget.report.id,
      status: _status,
      action: _status == 'RESOLVED' ? _action : 'NONE',
      note: _noteController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (updated == null) {
      final err = widget.getLastError();
      if (err != null) ErrorFeedback.showSnackBar(context, err);
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final canPickInReview = !widget.report.isInReview;
    final actionOptions = _allowedActions;
    if (!actionOptions.any((a) => a.$1 == _action)) {
      _action = 'NONE';
    }

    return AlertDialog(
      backgroundColor: AppColors.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Row(
        children: [
          Icon(Icons.shield_outlined, color: AppColors.primaryYellow),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Moderar denúncia',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${widget.report.targetTypeLabel} • ${widget.report.reasonLabel}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textWarmBrown,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Novo status',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: _inputDecoration(),
              items: [
                if (canPickInReview)
                  const DropdownMenuItem(value: 'IN_REVIEW', child: Text('Em análise')),
                const DropdownMenuItem(value: 'RESOLVED', child: Text('Resolvida')),
                const DropdownMenuItem(value: 'DISMISSED', child: Text('Descartada')),
              ],
              onChanged: _submitting
                  ? null
                  : (val) {
                      if (val == null) return;
                      setState(() {
                        _status = val;
                        if (_status != 'RESOLVED') _action = 'NONE';
                      });
                    },
            ),
            if (_status == 'RESOLVED') ...[
              const SizedBox(height: 14),
              const Text(
                'Ação de moderação',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _action,
                decoration: _inputDecoration(),
                items: actionOptions
                    .map((opt) => DropdownMenuItem(value: opt.$1, child: Text(opt.$2)))
                    .toList(growable: false),
                onChanged: _submitting
                    ? null
                    : (val) {
                        if (val != null) setState(() => _action = val);
                      },
              ),
            ],
            const SizedBox(height: 14),
            const Text(
              'Nota de moderação (opcional)',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _noteController,
              enabled: !_submitting,
              maxLines: 3,
              maxLength: 500,
              decoration: _inputDecoration(
                hint: 'Descreva o motivo da decisão para auditoria...',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _submitting ? null : _handleConfirm,
          style: ElevatedButton.styleFrom(
            backgroundColor: _action == 'NONE' ? AppColors.primaryYellow : AppColors.error,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Aplicar decisão'),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({String? hint}) => InputDecoration(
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
