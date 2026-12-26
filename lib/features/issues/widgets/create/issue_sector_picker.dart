import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/campus_model.dart';
import '../../../../data/models/sector_model.dart';

class IssueCampusSectorPicker extends StatelessWidget {
  final List<CampusModel> campuses;
  final List<SectorModel> sectors;
  final String? selectedCampusId;
  final SectorModel? selectedSector;
  final bool isLoading;
  final ValueChanged<CampusModel> onCampusSelected;
  final ValueChanged<SectorModel> onSectorSelected;
  final VoidCallback onRetry;

  const IssueCampusSectorPicker({
    super.key,
    required this.campuses,
    required this.sectors,
    required this.selectedCampusId,
    required this.selectedSector,
    required this.isLoading,
    required this.onCampusSelected,
    required this.onSectorSelected,
    required this.onRetry,
  });

  CampusModel? get _selectedCampus {
    for (final campus in campuses) {
      if (campus.id == selectedCampusId) return campus;
    }
    return null;
  }

  void _openCampusModal(BuildContext context) {
    if (campuses.isEmpty) {
      onRetry();
      return;
    }
    _showPickerSheet<CampusModel>(
      context: context,
      title: 'Selecione o Campus',
      items: campuses,
      labelBuilder: (item) => item.name,
      isSelected: (item) => item.id == selectedCampusId,
      onSelect: onCampusSelected,
    );
  }

  void _openSectorModal(BuildContext context) {
    if (sectors.isEmpty) {
      onRetry();
      return;
    }
    _showPickerSheet<SectorModel>(
      context: context,
      title: 'Selecione o Setor',
      items: sectors,
      labelBuilder: (item) => item.name,
      isSelected: (item) => item.id == selectedSector?.id,
      onSelect: onSectorSelected,
    );
  }

  void _showPickerSheet<T>({
    required BuildContext context,
    required String title,
    required List<T> items,
    required String Function(T) labelBuilder,
    required bool Function(T) isSelected,
    required ValueChanged<T> onSelect,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.65,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textWarmBrown,
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, index) {
                  final item = items[index];
                  final selected = isSelected(item);
                  return Material(
                    color: selected
                        ? AppColors.primaryYellowSoft
                        : AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        onSelect(item);
                        Navigator.of(ctx).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? AppColors.primaryYellow
                                : AppColors.borderLight,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                labelBuilder(item),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: selected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: selected
                                      ? AppColors.textWarmBrown
                                      : AppColors.textDark,
                                ),
                              ),
                            ),
                            Icon(
                              selected
                                  ? Icons.check_circle_rounded
                                  : Icons.chevron_right_rounded,
                              size: 20,
                              color: selected
                                  ? AppColors.textYellowLink
                                  : AppColors.textLight,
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final campusName = _selectedCampus?.name;
    final sectorName = selectedSector?.name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PickerButton(
          icon: Icons.account_balance_outlined,
          label: campusName ??
              (isLoading ? 'Carregando campi...' : 'Selecione o campus'),
          hasValue: campusName != null,
          isLoading: isLoading && campuses.isEmpty,
          onTap: () => _openCampusModal(context),
        ),
        const SizedBox(height: 12),
        _PickerButton(
          icon: Icons.location_on_outlined,
          label: sectorName ??
              (isLoading ? 'Carregando setores...' : 'Selecione o setor'),
          hasValue: sectorName != null,
          isLoading: isLoading && sectors.isEmpty,
          onTap: () => _openSectorModal(context),
        ),
      ],
    );
  }
}

class _PickerButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool hasValue;
  final bool isLoading;
  final VoidCallback onTap;

  const _PickerButton({
    required this.icon,
    required this.label,
    required this.hasValue,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: hasValue
              ? AppColors.primaryYellowTint
              : AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hasValue
                ? AppColors.primaryYellow.withValues(alpha: 0.75)
                : AppColors.borderLight,
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: hasValue
                  ? AppColors.textWarmBrown
                  : AppColors.textYellowLink,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: hasValue
                      ? AppColors.textWarmBrown
                      : AppColors.textLight,
                  fontWeight: hasValue ? FontWeight.w700 : FontWeight.normal,
                ),
              ),
            ),
            if (isLoading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primaryYellow,
                ),
              )
            else
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textYellowLink,
                size: 22,
              ),
          ],
        ),
      ),
    );
  }
}
