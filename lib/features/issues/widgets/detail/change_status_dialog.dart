import 'package:flutter/material.dart';

import '../../../../core/errors/error_feedback.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/issue_model.dart';
import '../../../../data/models/issue_status_change_model.dart';
import '../../../../data/models/user_model.dart';
import '../../viewmodels/issue_status_viewmodel.dart';

/// Verifica se o usuário possui perfil RBAC (`STAFF` do mesmo setor ou `ADMIN`)
/// para alterar/concluir o status da ocorrência.
bool canUserChangeIssueStatus({
  required bool isLoggedIn,
  UserModel? user,
  IssueModel? issue,
}) {
  if (!isLoggedIn || user == null) return false;
  final role = user.role.trim().toUpperCase();
  if (role == 'ADMIN') return true;
  if (role != 'STAFF') return false;
  if (issue == null) return true;
  return user.managesIssueSector(issue);
}

/// Abre o modal de alteração de status e exibe confirmação ao concluir.
Future<void> openChangeIssueStatusDialog(
  BuildContext context, {
  required IssueModel issue,
  required IssueStatusViewModel viewModel,
}) async {
  final result = await showDialog<IssueStatusChangeResultModel>(
    context: context,
    builder: (_) => ChangeStatusDialog(issue: issue, viewModel: viewModel),
  );
  if (!context.mounted || result == null) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('Status atualizado para "${result.issue.status}".'),
    ),
  );
}

/// Marca a ocorrência como feita (`RESOLVED`) com feedback imediato ao responsável.
Future<void> markIssueAsDoneWithFeedback(
  BuildContext context, {
  required IssueModel issue,
  required IssueStatusViewModel viewModel,
  required String sectorName,
}) async {
  final result = await viewModel.changeStatus(
    issueId: issue.id,
    status: 'RESOLVED',
    note: 'Ocorrência marcada como feita pelo setor de $sectorName.',
  );
  if (!context.mounted) return;
  if (result == null) {
    if (viewModel.error != null) ErrorFeedback.showSnackBar(context, viewModel.error!);
    return;
  }
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Ocorrência marcada como feita!'),
      backgroundColor: AppColors.textDark,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// Modal para transição de status com justificativa obrigatória na reabertura.
class ChangeStatusDialog extends StatefulWidget {
  final IssueModel issue;
  final IssueStatusViewModel viewModel;

  const ChangeStatusDialog({
    super.key,
    required this.issue,
    required this.viewModel,
  });

  @override
  State<ChangeStatusDialog> createState() => _ChangeStatusDialogState();
}

class _ChangeStatusDialogState extends State<ChangeStatusDialog> {
  static const List<(String, String)> _options = [
    ('PENDING', 'Pendente'),
    ('IN_PROGRESS', 'Em andamento'),
    ('RESOLVED', 'Resolvido'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();
  late final String _currentCode;
  late String _selectedStatus;

  @override
  void initState() {
    super.initState();
    _currentCode = _resolveCurrentCode(widget.issue);
    _selectedStatus = switch (_currentCode) {
      'PENDING' => 'IN_PROGRESS',
      'IN_PROGRESS' => 'RESOLVED',
      _ => 'IN_PROGRESS',
    };
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String _resolveCurrentCode(IssueModel issue) {
    final code = issue.statusCode?.trim().toUpperCase();
    if (code != null && code.isNotEmpty) return code;
    final lower = issue.status.toLowerCase();
    if (lower.startsWith('resolv')) return 'RESOLVED';
    if (lower.contains('andamento')) return 'IN_PROGRESS';
    return 'PENDING';
  }

  bool get _isReopening => _currentCode == 'RESOLVED';

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final result = await widget.viewModel.changeStatus(
      issueId: widget.issue.id,
      status: _selectedStatus,
      note: _noteController.text.trim(),
    );
    if (!mounted) return;
    if (result == null) {
      final err = widget.viewModel.error;
      if (err != null) ErrorFeedback.showSnackBar(context, err);
      return;
    }
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final isBusy = widget.viewModel.isUpdating;
        return AlertDialog(
          backgroundColor: AppColors.cardBackground,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppColors.borderLight),
          ),
          title: const Text(
            'Alterar status',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status atual: ${widget.issue.status}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _options.map((entry) {
                        final (code, label) = entry;
                        final isCurrent = code == _currentCode;
                        return ChoiceChip(
                          label: Text(label),
                          selected: _selectedStatus == code,
                          onSelected: isBusy || isCurrent
                              ? null
                              : (_) => setState(() => _selectedStatus = code),
                        );
                      }).toList(growable: false),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _noteController,
                      enabled: !isBusy,
                      maxLines: 3,
                      maxLength: 500,
                      decoration: InputDecoration(
                        labelText: _isReopening
                            ? 'Justificativa da reabertura *'
                            : 'Observação (opcional)',
                        hintText: _isReopening
                            ? 'Explique por que a ocorrência está sendo reaberta...'
                            : 'Ex.: Equipe técnica acionada para reparo.',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (_isReopening && (value == null || value.trim().length < 3)) {
                          return 'Informe uma justificativa (mínimo 3 caracteres) para reabrir.';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isBusy ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: isBusy ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryYellow,
                foregroundColor: Colors.white,
              ),
              child: Text(isBusy ? 'Atualizando...' : 'Confirmar'),
            ),
          ],
        );
      },
    );
  }
}
