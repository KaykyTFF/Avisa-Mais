import '../../core/errors/app_exception.dart';
import '../models/issue_history_model.dart';
import '../models/issue_model.dart';
import '../models/issue_status_change_model.dart';
import '../models/user_model.dart';
import 'issue_repository.dart';

/// Contrato para alteração de status de ocorrências com trilha de auditoria.
abstract interface class IssueStatusRepository {
  Future<IssueStatusChangeResultModel> changeStatus({
    required String issueId,
    required String status,
    String note = '',
  });
}

/// Implementação em memória para testes isolados e demonstração offline.
class InMemoryIssueStatusRepository implements IssueStatusRepository {
  final IssueRepository _issueRepository;
  final UserModel? Function()? currentUserProvider;
  final String _actorId;
  final String _actorName;

  InMemoryIssueStatusRepository({
    required this._issueRepository,
    this.currentUserProvider,
    this._actorId = 'staff_01',
    this._actorName = 'Equipe Técnica IFPI',
  });

  @override
  Future<IssueStatusChangeResultModel> changeStatus({
    required String issueId,
    required String status,
    String note = '',
  }) async {
    final current = _issueRepository.getIssueById(issueId);
    if (current == null) throw AppException.notFound();

    final activeActor = currentUserProvider?.call();
    if (activeActor != null &&
        activeActor.isSectorManager &&
        !activeActor.managesIssueSector(current)) {
      throw const AppException(
        statusCode: 403,
        code: 'SECTOR_MISMATCH',
        message: 'Você só pode marcar como resolvida ocorrências do seu próprio setor.',
      );
    }

    final normalizedTo = status.trim().toUpperCase();
    final currentCode = _resolveCode(current);
    final cleanNote = note.trim();

    if (currentCode == normalizedTo) {
      throw const AppException(
        statusCode: 400,
        code: 'INVALID_STATUS_TRANSITION',
        message: 'Issue is already in the informed status.',
      );
    }
    if (currentCode == 'RESOLVED' && cleanNote.length < 3) {
      throw const AppException(
        statusCode: 400,
        code: 'REOPEN_NOTE_REQUIRED',
        message: 'A justification note is required when reopening a resolved issue.',
      );
    }

    final toLabel = IssueModel.normalizeStatusLabel(normalizedTo);
    final updated = current.copyWith(status: toLabel, statusCode: normalizedTo);
    _issueRepository.replaceIssue(updated);

    final entry = IssueStatusHistoryModel(
      id: 'hist_${issueId}_${DateTime.now().microsecondsSinceEpoch}',
      fromStatus: currentCode,
      fromStatusLabel: IssueModel.normalizeStatusLabel(currentCode),
      toStatus: normalizedTo,
      toStatusLabel: toLabel,
      changedById: activeActor?.id ?? _actorId,
      changedByName: (activeActor?.name.trim().isNotEmpty ?? false)
          ? activeActor!.name.trim()
          : _actorName,
      note: cleanNote,
      createdAt: DateTime.now().toUtc(),
    );
    return IssueStatusChangeResultModel(issue: updated, historyEntry: entry);
  }

  String _resolveCode(IssueModel issue) {
    final code = issue.statusCode?.trim().toUpperCase();
    if (code != null && code.isNotEmpty) return code;
    final lower = issue.status.toLowerCase();
    if (lower.startsWith('resolv')) return 'RESOLVED';
    if (lower.contains('andamento')) return 'IN_PROGRESS';
    return 'PENDING';
  }
}
