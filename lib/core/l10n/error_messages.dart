import '../errors/app_exception.dart';
import 'generated/app_localizations.dart';

/// Translated message for each error code.
extension ErrorMessages on AppLocalizations {
  String errorMessage(Object? error) {
    final AppErrorCode code = error is AppException ? error.code : AppErrorCode.unknown;
    return switch (code) {
      AppErrorCode.network => errorNetwork,
      AppErrorCode.permissionDenied => errorPermissionDenied,
      AppErrorCode.notFound => errorNotFound,
      AppErrorCode.invalidInviteCode => errorInvalidInviteCode,
      AppErrorCode.expiredInviteCode => errorExpiredInviteCode,
      AppErrorCode.alreadyMember => errorAlreadyMember,
      AppErrorCode.authCancelled => errorAuthCancelled,
      AppErrorCode.authFailed => errorAuthFailed,
      AppErrorCode.authUnavailable => errorAuthFailed,
      AppErrorCode.authProviderUnsupported => errorAuthProviderUnsupported,
      AppErrorCode.accountDisabled => errorAccountDisabled,
      AppErrorCode.sessionExpired => errorSessionExpired,
      AppErrorCode.requiresRecentLogin => errorRequiresRecentLogin,
      AppErrorCode.backendUnavailable => errorBackendUnavailable,
      AppErrorCode.purchaseUnavailable => errorPurchaseUnavailable,
      AppErrorCode.placeAlertLimitReached => errorPlaceAlertLimit,
      AppErrorCode.notAdmin => errorNotAdmin,
      AppErrorCode.lastAdmin => errorLastAdmin,
      AppErrorCode.locationServicesDisabled => errorLocationServicesDisabled,
      AppErrorCode.locationPermissionDenied => errorLocationPermissionDenied,
      AppErrorCode.unknown => errorUnknown,
    };
  }
}
