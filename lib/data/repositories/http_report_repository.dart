import '../../core/errors/app_exception.dart';
import '../../core/network/api_endpoints.dart';
import '../models/report_model.dart';
import '../services/api_client_service.dart';
import 'report_repository.dart';

/// Implementação HTTP real de [ReportRepository] integrada à `avisa-mais-api`.
class HttpReportRepository implements ReportRepository {
  final ApiClientService _http;

  HttpReportRepository({required ApiClientService apiClient}) : _http = apiClient;

  @override
  Future<ReportModel> createReport({
    required String targetType,
    required String targetId,
    required String reason,
    String description = '',
  }) =>
      _guard(() async {
        final res = await _http.postJson(
          ApiEndpoints.reports,
          body: <String, dynamic>{
            'targetType': targetType,
            'targetId': targetId,
            'reason': reason,
            'description': description.trim(),
          },
          authenticated: true,
        );
        return ReportModel.fromJson(res);
      });

  @override
  Future<List<ReportModel>> fetchMyReports({
    String? status,
    String? targetType,
    int page = 1,
    int limit = 50,
  }) =>
      _guard(() async {
        final res = await _http.getJson(
          ApiEndpoints.myReports,
          queryParameters: <String, String>{
            'page': '$page',
            'limit': '$limit',
            if (status != null && status.isNotEmpty) 'status': status,
            if (targetType != null && targetType.isNotEmpty) 'targetType': targetType,
          },
          authenticated: true,
        );
        final raw = res['data'];
        if (raw is! List<dynamic>) return const <ReportModel>[];
        return List.unmodifiable(
          raw.whereType<Map<String, dynamic>>().map(ReportModel.fromJson),
        );
      });

  @override
  Future<ReportModerationQueueModel> fetchModerationQueue({
    String? status,
    String? targetType,
    String? reason,
    int page = 1,
    int limit = 50,
  }) =>
      _guard(() async {
        final res = await _http.getJson(
          ApiEndpoints.reports,
          queryParameters: <String, String>{
            'page': '$page',
            'limit': '$limit',
            if (status != null && status.isNotEmpty) 'status': status,
            if (targetType != null && targetType.isNotEmpty) 'targetType': targetType,
            if (reason != null && reason.isNotEmpty) 'reason': reason,
          },
          authenticated: true,
        );
        return ReportModerationQueueModel.fromJson(res);
      });

  @override
  Future<ReportModel> moderateReport({
    required String reportId,
    required String status,
    String action = 'NONE',
    String note = '',
  }) =>
      _guard(() async {
        final res = await _http.patchJson(
          ApiEndpoints.moderateReport(reportId),
          body: <String, dynamic>{
            'status': status,
            'action': action,
            'note': note.trim(),
          },
          authenticated: true,
        );
        return ReportModel.fromJson(res);
      });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw AppException.fromError(error);
    }
  }
}
