enum AppErrorCode {
  network,
  permissionDenied,
  notFound,
  alreadyMember,
  authCancelled,
  authFailed,
  authUnavailable,
  authProviderUnsupported,
  invalidEmail,
  invalidCredentials,
  emailAlreadyInUse,
  weakPassword,
  tooManyRequests,
  accountDisabled,
  sessionExpired,
  requiresRecentLogin,
  backendUnavailable,
  notConnected,
  groupFull,
  inviteInvalid,
  inviteExpired,
  inviteRevoked,
  groupUnavailable,
  requestRejected,
  notGroupAdmin,
  tripNeedsSharing,
  purchaseFailed,
  billingUnavailable,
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
