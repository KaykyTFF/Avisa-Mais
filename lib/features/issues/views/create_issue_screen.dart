import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/error_feedback.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/campus_model.dart';
import '../../../data/models/issue_model.dart';
import '../../../data/models/sector_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/app_bottom_nav_bar.dart';
import '../../../widgets/app_hero_header.dart';
import '../widgets/create/create_issue_form.dart';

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
  String? _photoDataUri;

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
    final dataUri = await _issueViewModel.pickIssuePhoto(
      fromCamera: fromCamera,
    );
    if (!mounted) return;
    if (dataUri != null) {
      setState(() => _photoDataUri = dataUri);
      return;
    }
    final err = _issueViewModel.error;
    if (err != null) {
      ErrorFeedback.showSnackBar(context, err);
    }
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecione o campus e o setor da ocorrência.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final campusName = _issueViewModel.campuses
        .where((c) => c.id == campusId)
        .map((c) => c.name)
        .firstOrNull;
    final locationLabel = campusName != null && campusName.isNotEmpty
        ? '${sector.name} - $campusName'
        : sector.name;

    final created = await _issueViewModel.createIssue(
      title: _titleController.text.trim(),
      campusId: campusId,
      sectorId: sector.id,
      locationLabel: locationLabel,
      description: _descriptionController.text.trim(),
      imageUrl: _photoDataUri,
    );
    if (!mounted) return;

    if (created == null) {
      final error = _issueViewModel.error;
      if (error != null) ErrorFeedback.showSnackBar(context, error);
      return;
    }

    _resetForm();
    _showCreatedSnackBar(created);

    if (widget.onIssueCreated != null) {
      widget.onIssueCreated!(created);
    } else if (widget.isEmbedded && widget.onBackToHome != null) {
      widget.onBackToHome!();
    } else {
      Navigator.of(context).pop(created);
    }
  }

  void _resetForm() {
    _titleController.clear();
    _descriptionController.clear();
    setState(() {
      _selectedSector = null;
      _photoDataUri = null;
    });
  }

  void _showCreatedSnackBar(IssueModel created) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primaryYellowDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text('Ocorrência criada com sucesso!')),
          ],
        ),
        action: SnackBarAction(
          label: 'VER',
          textColor: Colors.white,
          onPressed: () {
            if (widget.onOpenIssue != null) {
              widget.onOpenIssue!(created.id);
            } else {
              Navigator.of(context).pushNamed(
                AppRoutes.issueDetail,
                arguments: created.id,
              );
            }
          },
        ),
      ),
    );
  }

  void _handleBack() {
    if (widget.isEmbedded && widget.onBackToHome != null) {
      widget.onBackToHome!();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _openNotifications() {
    if (widget.onNotificationsTap != null) {
      widget.onNotificationsTap!();
    } else {
      Navigator.of(context).pushNamed(AppRoutes.notifications);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          widget.isEmbedded ? Colors.transparent : AppColors.backgroundLight,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: Container(color: AppColors.backgroundLight)),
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
                  listenable: _issueViewModel,
                  builder: (context, _) => SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppPageTitleRow(
                              title: 'Criar ocorrência',
                              onBack: _handleBack,
                            ),
                            const SizedBox(height: 12),
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.cardBackground,
                                borderRadius: BorderRadius.circular(28),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        Colors.black.withValues(alpha: 0.10),
                                    blurRadius: 28,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              padding:
                                  const EdgeInsets.fromLTRB(22, 20, 22, 24),
                              child: CreateIssueForm(
                                formKey: _formKey,
                                titleController: _titleController,
                                descriptionController: _descriptionController,
                                photoDataUri: _photoDataUri,
                                campuses: _issueViewModel.campuses,
                                sectors: _issueViewModel.sectors,
                                selectedCampusId:
                                    _issueViewModel.selectedCampusId,
                                selectedSector: _selectedSector,
                                isLoadingCatalog:
                                    _issueViewModel.isLoadingCatalog,
                                isSubmitting: _issueViewModel.isSubmitting,
                                onPickCamera: () =>
                                    _handlePickPhoto(fromCamera: true),
                                onPickGallery: () =>
                                    _handlePickPhoto(fromCamera: false),
                                onRemovePhoto: () =>
                                    setState(() => _photoDataUri = null),
                                onCampusSelected: _handleCampusSelected,
                                onSectorSelected: (sector) =>
                                    setState(() => _selectedSector = sector),
                                onRetryCatalog: () =>
                                    _issueViewModel.loadCampusesAndSectors(
                                  preferredCampusId:
                                      _authViewModel.currentUser?.campusId,
                                ),
                                onSubmit: _handleSubmit,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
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
                onHomeTap: () => Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.home,
                  (route) => false,
                ),
                onHistoryTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.history),
                onPlusTap: () {},
                onProfileTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.profile),
                onSettingsTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.settings),
              ),
            ),
        ],
      ),
    );
  }
}
