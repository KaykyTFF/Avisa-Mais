/// Rotas versionadas da `avisa-mais-api` (`/api/v1/...`).
///
/// Todas as chamadas HTTP do aplicativo devem referenciar estas constantes
/// em vez de concatenar strings manualmente em telas ou repositórios.
abstract final class ApiEndpoints {
  static const String apiPrefix = '/api/v1';

  // Health
  static const String healthLive = '$apiPrefix/health/live';
  static const String healthReady = '$apiPrefix/health/ready';

  // Auth
  static const String authRegister = '$apiPrefix/auth/register';
  static const String authVerifyOtp = '$apiPrefix/auth/otp/verify';
  static const String authResendOtp = '$apiPrefix/auth/otp/resend';
  static const String authLogin = '$apiPrefix/auth/login';
  static const String authSectorLogin = '$apiPrefix/auth/sector-login';
  static const String authRefresh = '$apiPrefix/auth/refresh';
  static const String authLogout = '$apiPrefix/auth/logout';
  static const String authForgotPassword = '$apiPrefix/auth/password/forgot';
  static const String authResetPassword = '$apiPrefix/auth/password/reset';

  // Users
  static const String currentUser = '$apiPrefix/users/me';
  static const String currentUserPassword = '$apiPrefix/users/me/password';
  static const String currentUserSuspend = '$apiPrefix/users/me/suspend';
  static String reportUser(String userId) => '$apiPrefix/users/$userId/report';

  // Campuses & Sectors
  static const String campuses = '$apiPrefix/campuses';
  static String campusSectors(String campusId) =>
      '$apiPrefix/campuses/$campusId/sectors';

  // Issues, Votes & Comments
  static const String issues = '$apiPrefix/issues';
  static const String issuesHistory = '$apiPrefix/issues/history';
  static String issueById(String issueId) => '$apiPrefix/issues/$issueId';
  static String issueHistory(String issueId) =>
      '$apiPrefix/issues/$issueId/history';
  static String issueStatus(String issueId) =>
      '$apiPrefix/issues/$issueId/status';
  static String issueVote(String issueId) => '$apiPrefix/issues/$issueId/vote';
  static String issueVotes(String issueId) =>
      '$apiPrefix/issues/$issueId/votes';
  static String issueComments(String issueId) =>
      '$apiPrefix/issues/$issueId/comments';
  static String issueCommentById(String issueId, String commentId) =>
      '$apiPrefix/issues/$issueId/comments/$commentId';

  // Uploads (MinIO / S3)
  static const String uploadIssueImage = '$apiPrefix/uploads/issues';
  static const String uploadAvatarImage = '$apiPrefix/uploads/avatars';

  // Notifications
  static const String notifications = '$apiPrefix/notifications';
  static const String notificationsReadAll = '$apiPrefix/notifications/read-all';
  static const String notificationPreferences = '$apiPrefix/notifications/preferences';
  static const String notificationDevices = '$apiPrefix/notifications/devices';
  static const String notificationDevicesUnregister =
      '$apiPrefix/notifications/devices/unregister';
  static String notificationDeviceById(String deviceId) =>
      '$apiPrefix/notifications/devices/$deviceId';
  static String notificationRead(String notificationId) =>
      '$apiPrefix/notifications/$notificationId/read';

  // Reports & Content Moderation
  static const String reports = '$apiPrefix/reports';
  static const String myReports = '$apiPrefix/reports/mine';
  static String reportById(String reportId) => '$apiPrefix/reports/$reportId';
  static String moderateReport(String reportId) =>
      '$apiPrefix/reports/$reportId/moderate';
}
