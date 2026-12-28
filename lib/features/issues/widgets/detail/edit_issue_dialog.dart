import 'package:flutter/material.dart';

import '../../../../core/errors/error_feedback.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/issue_model.dart';
import '../../../../data/models/user_model.dart';
import '../../viewmodels/issue_viewmodel.dart';

/// Verifica se o usuário autenticado pode editar/excluir a ocorrência:
/// `STAFF`/`ADMIN` sempre; autor somente enquanto o status for `PENDING`.
bool canUserManageIssue(IssueModel issue, {required bool isLoggedIn, UserModel? user}) {
  if (!isLoggedIn || user == null) return false;
  final role = user.role.trim().toUpperCase();
  if (role == 'STAFF' || role == 'ADMIN') return true;
  final isAuthor = issue.authorId != null && issue.authorId == user.id;
  final isPending = issue.statusCode?.toUpperCase() == 'PENDING' ||
      issue.status.toLowerCase().startsWith('pend');
  return isAuthor && isPending;
}

/// Exibe confirmação padronizada antes de excluir um comentário da ocorrência.
Future<bool> showDeleteCommentDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Excluir comentário'),
      content: const Text('Deseja remover este comentário da ocorrência?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
          child: const Text('Excluir'),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// Exibe confirmação padronizada antes de executar soft delete de uma ocorrência.
Future<bool> showDeleteIssueDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Excluir ocorrência'),
      content: const Text(
        'Tem certeza que deseja excluir esta ocorrência (ex.: repetida ou já resolvida)? Ela deixará de aparecer no feed e no histórico.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
          child: const Text('Excluir'),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// Abre o modal de edição e exibe confirmação ao atualizar a ocorrência.
Future<void> openEditIssueDialog(
  BuildContext context, {
  required IssueModel issue,
  required IssueViewModel viewModel,
}) async {
  final updated = await showDialog<IssueModel>(
    context: context,
    builder: (_) => EditIssueDialog(issue: issue, viewModel: viewModel),
  );
  if (!context.mounted || updated == null) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Ocorrência atualizada com sucesso!')),
  );
}

/// Modal para edição dos dados de uma ocorrência ativa (`PATCH /api/v1/issues/{id}`).
class EditIssueDialog extends StatefulWidget {
  final IssueModel issue;
  final IssueViewModel viewModel;

  const EditIssueDialog({
    super.key,
    required this.issue,
    required this.viewModel,
  });

  @override
  State<EditIssueDialog> createState() => _EditIssueDialogState();
}

class _EditIssueDialogState extends State<EditIssueDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  String? _selectedCampusId;
  String? _selectedSectorId;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.issue.title);
    _descriptionController =
        TextEditingController(text: widget.issue.description ?? '');
    _selectedCampusId = widget.issue.campusId;
    _selectedSectorId = widget.issue.sectorId;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCatalog());
  }

  Future<void> _loadCatalog() async {
    await widget.viewModel.loadCampusesAndSectors(
      preferredCampusId: _selectedCampusId,
    );
    if (!mounted) return;
    setState(() {
      _selectedCampusId ??= widget.viewModel.selectedCampusId;
      final hasSector = _selectedSectorId != null &&
          widget.viewModel.sectors.any((s) => s.id == _selectedSectorId);
      if (!hasSector) {
        _selectedSectorId = widget.viewModel.sectors.firstOrNull?.id;
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _onCampusChanged(String? campusId) async {
    if (campusId == null || campusId == _selectedCampusId) return;
    setState(() {
      _selectedCampusId = campusId;
      _selectedSectorId = null;
    });
    await widget.viewModel.loadSectorsForCampus(campusId);
    if (!mounted) return;
    setState(() {
      _selectedSectorId = widget.viewModel.sectors.firstOrNull?.id;
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final campusName = widget.viewModel.campuses
        .where((c) => c.id == _selectedCampusId)
        .map((c) => c.name)
        .firstOrNull;
    final sectorName = widget.viewModel.sectors
        .where((s) => s.id == _selectedSectorId)
        .map((s) => s.name)
        .firstOrNull;
    final locationLabel = (sectorName != null && campusName != null)
        ? '$sectorName - $campusName'
        : null;

    final updated = await widget.viewModel.updateIssue(
      id: widget.issue.id,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      campusId: _selectedCampusId,
      sectorId: _selectedSectorId,
      locationLabel: locationLabel,
    );
    if (!mounted) return;

    if (updated == null) {
      final error = widget.viewModel.error;
      if (error != null) ErrorFeedback.showSnackBar(context, error);
      return;
    }
    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final campuses = widget.viewModel.campuses;
        final sectors = widget.viewModel.sectors;
        final isBusy = widget.viewModel.isSubmitting;
        final campusValue = campuses.any((c) => c.id == _selectedCampusId)
            ? _selectedCampusId
            : null;
        final sectorValue = sectors.any((s) => s.id == _selectedSectorId)
            ? _selectedSectorId
            : null;

        return AlertDialog(
          title: const Text(
            'Editar ocorrência',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      enabled: !isBusy,
                      decoration: const InputDecoration(
                        labelText: 'Título',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().length < 3) {
                          return 'Informe um título com pelo menos 3 caracteres.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descriptionController,
                      enabled: !isBusy,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Descrição',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (campuses.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: campusValue,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Campus',
                          border: OutlineInputBorder(),
                        ),
                        items: campuses
                            .map(
                              (c) => DropdownMenuItem<String>(
                                value: c.id,
                                child: Text(c.name, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: isBusy ? null : _onCampusChanged,
                      ),
                    ],
                    if (sectors.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: sectorValue,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Setor',
                          border: OutlineInputBorder(),
                        ),
                        items: sectors
                            .map(
                              (s) => DropdownMenuItem<String>(
                                value: s.id,
                                child: Text(s.name, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: isBusy
                            ? null
                            : (v) => setState(() => _selectedSectorId = v),
                      ),
                    ],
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
              child: Text(isBusy ? 'Salvando...' : 'Salvar'),
            ),
          ],
        );
      },
    );
  }
}
