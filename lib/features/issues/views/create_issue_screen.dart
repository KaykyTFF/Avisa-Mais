import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/error_feedback.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/campus_model.dart';
import '../../../data/models/issue_model.dart';
import '../../../data/models/sector_model.dart';
import '../../../data/models/user_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_bottom_nav_bar.dart';
import '../../../widgets/app_hero_header.dart';
import '../../../widgets/manage_sectors_dialog.dart';
import '../widgets/create/create_issue_form.dart';
import '../widgets/create/issue_photo_editor_dialog.dart';
import '../widgets/create/sector_create_blocked_card.dart';

class CreateIssueScreen extends StatefulWidget {
  final bool isEmbedded;
  final bool showHeroHeader;
  final VoidCallback? onBackToHome;
  final ValueChanged<IssueModel>? onIssueCreated;
  final ValueChanged<String>? onOpenIssue;
  final VoidCallback? onNotificationsTap;
  final int unreadNotificationsCount;

  const CreateIssueScreen({
    super.key,
    this.isEmbedded = false,
    this.showHeroHeader = true,
    this.onBackToHome,
    this.onIssueCreated,
    this.onOpenIssue,
    this.onNotificationsTap,
    this.unreadNotificationsCount = 0,
  });

  @override
  State<CreateIssueScreen> createState() => _CreateIssueScreenState();
}

class _CreateIssueScreenState extends State<CreateIssueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _issueViewModel = AppDependencies.instance.issueViewModel;
  final _authViewModel = AppDependencies.instance.authViewModel;

  SectorModel? _selectedSector;
  final List<String> _photoDataUris = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _issueViewModel.loadCampusesAndSectors(
        preferredCampusId: _authViewModel.currentUser?.campusId,
      );
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _handlePickPhoto({required bool fromCamera}) async {
    final remaining = IssueModel.maxPhotos - _photoDataUris.length;
    if (remaining <= 0) return;

    final picked = fromCamera
        ? [?await _issueViewModel.pickIssuePhoto(fromCamera: true)]
        : await _issueViewModel.pickMultipleIssuePhotos(maxCount: remaining);
    if (!mounted) return;
    if (picked.isEmpty) {
      final err = _issueViewModel.error;
      if (err != null) ErrorFeedback.showSnackBar(context, err);
      return;
    }
    if (picked.length == 1) {
      final adjusted = await showIssuePhotoEditorDialog(context, imageDataUri: picked.first);
      if (!mounted || adjusted == null) return;
      setState(() => _photoDataUris.add(adjusted));
      return;
    }
    setState(() => _photoDataUris.addAll(picked.take(remaining)));
  }

  Future<void> _handleAdjustPhoto(int index) async {
    if (index < 0 || index >= _photoDataUris.length) return;
    final adjusted = await showIssuePhotoEditorDialog(context, imageDataUri: _photoDataUris[index]);
    if (!mounted || adjusted == null) return;
    setState(() => _photoDataUris[index] = adjusted);
  }

  void _handleRemovePhoto(int index) {
    if (index < 0 || index >= _photoDataUris.length) return;
    setState(() => _photoDataUris.removeAt(index));
  }

  void _handleSetCoverPhoto(int index) {
    if (index <= 0 || index >= _photoDataUris.length) return;
    setState(() => _photoDataUris.insert(0, _photoDataUris.removeAt(index)));
  }

  Future<void> _handleCampusSelected(CampusModel campus) async {
    setState(() => _selectedSector = null);
    await _issueViewModel.loadSectorsForCampus(campus.id);
  }

  Future<void> _handleSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final campusId = _issueViewModel.selectedCampusId;
    final sector = _selectedSector;
    if (campusId == null || sector == null) {
      ErrorFeedback.showMessage(
        context,
        title: 'Selecione o setor',
        message: 'Por favor, selecione o campus e o setor da ocorrência.',
        isError: true,
      );
      return;
    }

    final campusName = _issueViewModel.campuses
        .where((c) => c.id == campusId)
        .map((c) => c.name)
        .firstOrNull;
    final locationLabel =
        (campusName?.isNotEmpty ?? false) ? '${sector.name} - $campusName' : sector.name;

    final created = await _issueViewModel.createIssue(
      title: _titleController.text.trim(),
      campusId: campusId,
      sectorId: sector.id,
      locationLabel: locationLabel,
      description: _descriptionController.text.trim(),
      imageUrl: _photoDataUris.firstOrNull,
      imageUrls: List.unmodifiable(_photoDataUris),
    );
    if (!mounted) return;
    if (created == null) {
      if (_issueViewModel.error != null) ErrorFeedback.showSnackBar(context, _issueViewModel.error!);
      return;
    }

    _titleController.clear();
    _descriptionController.clear();
    setState(() {
      _selectedSector = null;
      _photoDataUris.clear();
    });
    if (_authViewModel.isLoggedIn) unawaited(_authViewModel.refreshProfile());
    showIssueCreatedSnackBar(
      context,
      created: created,
      onOpenIssue: widget.onOpenIssue,
    );

    if (widget.onIssueCreated != null) {
      widget.onIssueCreated!(created);
    } else if (widget.isEmbedded && widget.onBackToHome != null) {
      widget.onBackToHome!();
    } else {
      Navigator.of(context).pop(created);
    }
  }

  void _handleBack() => (widget.isEmbedded && widget.onBackToHome != null)
      ? widget.onBackToHome!()
      : Navigator.of(context).pop();

  void _openNotifications() => widget.onNotificationsTap != null
      ? widget.onNotificationsTap!()
      : Navigator.of(context).pushNamed(AppRoutes.notifications);

  void _openManageSectors() => showManageSectorsDialog(
        context,
        listenable: _issueViewModel,
        getCampuses: () => _issueViewModel.campuses,
        getSectors: () => _issueViewModel.sectors,
        getSelectedCampusId: () => _issueViewModel.selectedCampusId,
        isLoading: () => _issueViewModel.isLoadingCatalog,
        onLoadAll: (id) => _issueViewModel.loadCampusesAndSectors(preferredCampusId: id),
        onSelectCampus: _issueViewModel.loadSectorsForCampus,
        onCreateSector: (cId, name) => _issueViewModel.createSector(campusId: cId, name: name),
        getLastError: () => _issueViewModel.error,
        preferredCampusId: _authViewModel.currentUser?.campusId,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.isEmbedded ? Colors.transparent : AppColors.backgroundLight,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: ColoredBox(color: AppColors.backgroundLight)),
          Column(
            children: [
              if (widget.showHeroHeader)
                AppHeroHeader(
                  key: const Key('create_issue_hero_header'),
                  trailing: AppHeroNotificationButton(
                    unreadCount: widget.unreadNotificationsCount,
                    onTap: _openNotifications,
                  ),
                ),
              Expanded(
                child: ListenableBuilder(
                  listenable: Listenable.merge([_issueViewModel, _authViewModel]),
                  builder: (context, _) {
                    final isSectorManager = _authViewModel.currentUser?.isSectorManager ?? false;
                    final stats = UserIssueStatsModel.computeForUser(
                      user: _authViewModel.currentUser,
                      issues: _issueViewModel.allIssues,
                    );
                    final limitReached = _authViewModel.isLoggedIn && !isSectorManager && stats.hasReachedActiveLimit;
                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppPageTitleRow(
                                title: isSectorManager ? 'Salas e Setores' : 'Criar ocorrência',
                                onBack: _handleBack,
                              ),
                              if (limitReached)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Container(
                                    key: const Key('create_issue_limit_banner'),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: AppColors.errorBg,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
                                    ),
                                    child: Text(
                                      'Você já possui ${stats.maxActive}/${stats.maxActive} ocorrências ativas. Aguarde a resolução de uma antes de publicar outra.',
                                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.error),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 12),
                              if (isSectorManager)
                                SectorCreateBlockedCard(onOpenManageSectors: _openManageSectors)
                              else
                                Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.cardBackground,
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(color: AppColors.borderLight),
                                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.045), blurRadius: 16, offset: const Offset(0, 5))],
                                  ),
                                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                                  child: CreateIssueForm(
                                    formKey: _formKey,
                                    titleController: _titleController,
                                    descriptionController: _descriptionController,
                                    photoDataUris: _photoDataUris,
                                    campuses: _issueViewModel.campuses,
                                    sectors: _issueViewModel.sectors,
                                    selectedCampusId: _issueViewModel.selectedCampusId,
                                    selectedSector: _selectedSector,
                                    isLoadingCatalog: _issueViewModel.isLoadingCatalog,
                                    isSubmitting: _issueViewModel.isSubmitting,
                                    onPickCamera: () => _handlePickPhoto(fromCamera: true),
                                    onPickGallery: () => _handlePickPhoto(fromCamera: false),
                                    onAdjustPhoto: _handleAdjustPhoto,
                                    onRemovePhoto: _handleRemovePhoto,
                                    onSetCoverPhoto: _handleSetCoverPhoto,
                                    onCampusSelected: _handleCampusSelected,
                                    onSectorSelected: (sector) => setState(() => _selectedSector = sector),
                                    onRetryCatalog: () => _issueViewModel.loadCampusesAndSectors(
                                      preferredCampusId: _authViewModel.currentUser?.campusId,
                                    ),
                                    onSubmit: _handleSubmit,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          if (!widget.isEmbedded)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AppBottomNavBar(
                currentTab: AppNavTab.create,
                onHomeTap: () => Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false),
                onHistoryTap: () => Navigator.of(context).pushNamed(AppRoutes.history),
                onPlusTap: () {},
                onProfileTap: () => Navigator.of(context).pushNamed(AppRoutes.profile),
                onSettingsTap: () => Navigator.of(context).pushNamed(AppRoutes.settings),
              ),
            ),
        ],
      ),
    );
  }
}
