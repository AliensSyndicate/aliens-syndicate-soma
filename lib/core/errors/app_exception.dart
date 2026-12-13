/// Error codes understood by the presentation layer. Each code maps to a
/// translated message (see `ErrorMessages`).
enum AppErrorCode {
  network,
  permissionDenied,
  notFound,
  invalidInviteCode,
  expiredInviteCode,
  alreadyMember,
  authCancelled,
  authFailed,
  authUnavailable,
  authProviderUnsupported,
  accountDisabled,
  sessionExpired,
  requiresRecentLogin,
  backendUnavailable,
  purchaseUnavailable,
  placeAlertLimitReached,
  notAdmin,
  lastAdmin,
  locationServicesDisabled,
  locationPermissionDenied,
  unknown,
}

class AppException implements Exception {
  const AppException(this.code, {this.details});

  final AppErrorCode code;
  final String? details;

  @override
  String toString() => 'AppException(${code.name}${details == null ? '' : ': $details'})';
}
