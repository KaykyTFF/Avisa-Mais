import '../../../core/errors/app_exception.dart';
import '../../../data/models/campus_model.dart';
import '../../../data/models/sector_model.dart';
import '../../../data/repositories/issue_repository.dart';

/// Gerencia o estado de carregamento do catálogo de campi e setores do [IssueViewModel].
class IssueCatalogLoader {
  final IssueRepository _repository;
  List<CampusModel> campuses = const [];
  List<SectorModel> sectors = const [];
  String? selectedCampusId;
  bool isLoading = false;

  IssueCatalogLoader({required this._repository});

  Future<void> loadAll({
    String? preferredCampusId,
    required void Function() onNotify,
    required void Function(AppException? error) onError,
  }) async {
    if (isLoading) return;
    isLoading = true;
    onError(null);
    onNotify();

    try {
      final fetched = await _repository.fetchCampuses();
      campuses = fetched;

      String? target = preferredCampusId ?? selectedCampusId;
      final hasTarget =
          target != null && fetched.any((campus) => campus.id == target);
      if (!hasTarget) {
        target = fetched.isNotEmpty ? fetched.first.id : null;
      }
      selectedCampusId = target;
      sectors =
          target != null ? await _repository.fetchSectors(target) : const [];
    } catch (error) {
      onError(AppException.fromError(error));
    } finally {
      isLoading = false;
      onNotify();
    }
  }

  Future<void> loadSectors({
    required String campusId,
    required void Function() onNotify,
    required void Function(AppException? error) onError,
  }) async {
    if (campusId.trim().isEmpty) return;
    selectedCampusId = campusId;
    isLoading = true;
    onError(null);
    onNotify();

    try {
      sectors = await _repository.fetchSectors(campusId);
    } catch (error) {
      onError(AppException.fromError(error));
    } finally {
      isLoading = false;
      onNotify();
    }
  }

  Future<SectorModel?> createSector({
    required String campusId,
    required String name,
    required void Function() onNotify,
    required void Function(AppException? error) onError,
  }) async {
    onError(null);
    onNotify();
    try {
      final created = await _repository.createSector(
        campusId: campusId,
        name: name,
      );
      if (selectedCampusId == campusId) {
        sectors = await _repository.fetchSectors(campusId);
      }
      onNotify();
      return created;
    } catch (error) {
      onError(AppException.fromError(error));
      onNotify();
      return null;
    }
  }
}
