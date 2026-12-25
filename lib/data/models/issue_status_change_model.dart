import 'issue_history_model.dart';
import 'issue_model.dart';

/// Resposta de `PATCH /api/v1/issues/{issueId}/status` contendo a ocorrência
/// atualizada e a nova entrada imutável registrada na linha do tempo.
class IssueStatusChangeResultModel {
  final IssueModel issue;
  final IssueStatusHistoryModel historyEntry;

  const IssueStatusChangeResultModel({
    required this.issue,
    required this.historyEntry,
  });

  factory IssueStatusChangeResultModel.fromJson(Map<String, dynamic> json) {
    final rawIssue = json['issue'];
    final rawEntry = json['historyEntry'];
    if (rawIssue is! Map<String, dynamic> || rawEntry is! Map<String, dynamic>) {
      throw const FormatException('Invalid IssueStatusChange JSON format.');
    }
    return IssueStatusChangeResultModel(
      issue: IssueModel.fromJson(rawIssue),
      historyEntry: IssueStatusHistoryModel.fromJson(rawEntry),
    );
  }
}
