import 'package:flutter/material.dart';

import '../core/errors/app_exception.dart';
import '../core/errors/error_feedback.dart';
import '../core/theme/app_colors.dart';
import '../data/models/campus_model.dart';
import '../data/models/sector_model.dart';

/// Modal para responsáveis de setor consultarem e cadastrarem novas salas e
/// setores em qualquer campus do IFPI.
Future<void> showManageSectorsDialog(
  BuildContext context, {
  required Listenable listenable,
  required List<CampusModel> Function() getCampuses,
  required List<SectorModel> Function() getSectors,
  required String? Function() getSelectedCampusId,
  required bool Function() isLoading,
  required Future<void> Function(String? preferredCampusId) onLoadAll,
  required Future<void> Function(String campusId) onSelectCampus,
  required Future<SectorModel?> Function(String campusId, String name)
      onCreateSector,
  required AppException? Function() getLastError,
  String? preferredCampusId,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ManageSectorsDialog(
      listenable: listenable,
      getCampuses: getCampuses,
      getSectors: getSectors,
      getSelectedCampusId: getSelectedCampusId,
      isLoading: isLoading,
      onLoadAll: onLoadAll,
      onSelectCampus: onSelectCampus,
      onCreateSector: onCreateSector,
      getLastError: getLastError,
      preferredCampusId: preferredCampusId,
    ),
  );
}

class _ManageSectorsDialog extends StatefulWidget {
  final Listenable listenable;
  final List<CampusModel> Function() getCampuses;
  final List<SectorModel> Function() getSectors;
  final String? Function() getSelectedCampusId;
  final bool Function() isLoading;
  final Future<void> Function(String? preferredCampusId) onLoadAll;
  final Future<void> Function(String campusId) onSelectCampus;
  final Future<SectorModel?> Function(String campusId, String name)
      onCreateSector;
  final AppException? Function() getLastError;
  final String? preferredCampusId;

  const _ManageSectorsDialog({
    required this.listenable,
    required this.getCampuses,
    required this.getSectors,
    required this.getSelectedCampusId,
    required this.isLoading,
    required this.onLoadAll,
    required this.onSelectCampus,
    required this.onCreateSector,
    required this.getLastError,
    this.preferredCampusId,
  });

  @override
  State<_ManageSectorsDialog> createState() => _ManageSectorsDialogState();
}

class _ManageSectorsDialogState extends State<_ManageSectorsDialog> {
  final _nameController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onLoadAll(widget.preferredCampusId);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit(String? campusId) async {
    final name = _nameController.text.trim();
    if (campusId == null || campusId.isEmpty || name.length < 2 || _isSaving) {
      return;
    }
    setState(() => _isSaving = true);
    final created = await widget.onCreateSector(campusId, name);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (created == null) {
      final err = widget.getLastError();
      if (err != null) ErrorFeedback.showSnackBar(context, err);
      return;
    }

    _nameController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${created.name}" adicionado ao campus!'),
        backgroundColor: AppColors.textDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  InputDecoration _fieldDecoration({String? labelText, String? hintText}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.borderLight),
    );
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      filled: true,
      fillColor: AppColors.surfaceSubtle,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: border,
      enabledBorder: border,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.listenable,
      builder: (context, _) {
        final campuses = widget.getCampuses();
        final sectors = widget.getSectors();
        final selectedId = widget.getSelectedCampusId();
        final loading = widget.isLoading();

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
                child: const Icon(
                  Icons.meeting_room_outlined,
                  size: 19,
                  color: AppColors.primaryYellow,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Salas e Setores',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Cadastre salas, laboratórios ou setores que ainda não aparecem no campus.',
                    style: TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.35),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    key: const Key('manage_sectors_campus_dropdown'),
                    initialValue: campuses.any((c) => c.id == selectedId) ? selectedId : null,
                    isExpanded: true,
                    decoration: _fieldDecoration(labelText: 'Campus'),
                    items: campuses
                        .map((c) => DropdownMenuItem<String>(
                              value: c.id,
                              child: Text(c.name, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value != null) widget.onSelectCampus(value);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('new_sector_name_input'),
                          controller: _nameController,
                          enabled: !_isSaving && selectedId != null,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(selectedId),
                          decoration: _fieldDecoration(
                            hintText: 'Ex.: Sala B-12 ou Lab. Redes',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        key: const Key('add_sector_submit_button'),
                        onPressed: _isSaving || selectedId == null ? null : () => _submit(selectedId),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryYellow,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Adicionar', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Cadastrados neste campus (${sectors.length})',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (loading && sectors.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: CircularProgressIndicator(color: AppColors.primaryYellow),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 210),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: sectors.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: AppColors.borderLight),
                        itemBuilder: (_, index) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 16,
                                color: AppColors.primaryYellow,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  sectors[index].name,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
