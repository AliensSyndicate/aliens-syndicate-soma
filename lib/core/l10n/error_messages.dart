import '../../data/models/group.dart';
import '../errors/app_exception.dart';
import 'generated/app_localizations.dart';

extension ErrorMessages on AppLocalizations {
  String errorMessage(Object? error) {
    final AppErrorCode code = error is AppException
        ? error.code
        : AppErrorCode.unknown;
    return switch (code) {
      AppErrorCode.network => errorNetwork,
      AppErrorCode.permissionDenied => errorPermissionDenied,
      AppErrorCode.notFound => errorNotFound,
      AppErrorCode.alreadyMember => errorAlreadyMember,
      AppErrorCode.authCancelled => errorAuthCancelled,
      AppErrorCode.authFailed => errorAuthFailed,
      AppErrorCode.authUnavailable => errorAuthFailed,
      AppErrorCode.authProviderUnsupported => errorAuthProviderUnsupported,
      AppErrorCode.invalidEmail => errorInvalidEmail,
      AppErrorCode.invalidCredentials => errorInvalidCredentials,
      AppErrorCode.emailAlreadyInUse => errorEmailAlreadyInUse,
      AppErrorCode.weakPassword => errorWeakPassword,
      AppErrorCode.tooManyRequests => errorTooManyRequests,
      AppErrorCode.accountDisabled => errorAccountDisabled,
      AppErrorCode.sessionExpired => errorSessionExpired,
      AppErrorCode.requiresRecentLogin => errorRequiresRecentLogin,
      AppErrorCode.backendUnavailable => errorBackendUnavailable,
      AppErrorCode.notConnected => errorNotConnected,
      AppErrorCode.groupFull => errorGroupFull(Group.maxMembers),
      AppErrorCode.inviteInvalid => errorInviteInvalid,
      AppErrorCode.inviteExpired => errorInviteExpired,
      AppErrorCode.inviteRevoked => errorInviteRevoked,
      AppErrorCode.groupUnavailable => errorGroupUnavailable,
      AppErrorCode.requestRejected => errorRequestRejected,
      AppErrorCode.notGroupAdmin => errorNotGroupAdmin,
      AppErrorCode.tripNeedsSharing => errorTripNeedsSharing,
      AppErrorCode.purchaseFailed => errorPurchaseFailed,
      AppErrorCode.billingUnavailable => errorBillingUnavailable,
      AppErrorCode.locationServicesDisabled => errorLocationServicesDisabled,
      AppErrorCode.locationPermissionDenied => errorLocationPermissionDenied,
      AppErrorCode.unknown => errorUnknown,
    };
  }
}
