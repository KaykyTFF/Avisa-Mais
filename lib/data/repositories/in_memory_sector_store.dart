import '../../core/errors/app_exception.dart';
import '../models/sector_model.dart';
import 'in_memory_issue_fixtures.dart';

/// Armazena salas e setores cadastrados em memória por campus para modo offline.
class InMemorySectorStore {
  final Map<String, List<SectorModel>> _customByCampus = {};

  List<SectorModel> listForCampus(String campusId) {
    const names = InMemoryIssueFixtures.defaultSectorNames;
    final defaults = List<SectorModel>.generate(
      names.length,
      (i) => SectorModel(id: '${campusId}_s${i + 1}', campusId: campusId, name: names[i]),
      growable: false,
    );
    return List.unmodifiable([...?_customByCampus[campusId], ...defaults]);
  }

  SectorModel create({required String campusId, required String name}) {
    final cleaned = name.trim();
    if (cleaned.length < 2) {
      throw AppException.validation(
        details: const ['Informe o nome da sala ou setor (mínimo 2 caracteres).'],
      );
    }
    final dup = listForCampus(campusId)
        .any((s) => s.name.toLowerCase() == cleaned.toLowerCase());
    if (dup) {
      throw const AppException(
        statusCode: 409,
        code: 'SECTOR_ALREADY_EXISTS',
        message: 'Já existe uma sala ou setor com esse nome neste campus.',
      );
    }
    final created = SectorModel(
      id: '${campusId}_custom_${DateTime.now().millisecondsSinceEpoch}',
      campusId: campusId,
      name: cleaned,
    );
    _customByCampus.putIfAbsent(campusId, () => []).insert(0, created);
    return created;
  }
}
