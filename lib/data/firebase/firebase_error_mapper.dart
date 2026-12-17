import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_exception.dart';

abstract final class FirebaseErrorMapper {
  static AppException map(Object error) {
    if (error is AppException) return error;
    if (error is FirebaseAuthException) {
      return AppException(switch (error.code) {
        'network-request-failed' => AppErrorCode.network,
        'user-disabled' => AppErrorCode.accountDisabled,
        'invalid-email' => AppErrorCode.invalidEmail,
        'wrong-password' ||
        'invalid-credential' ||
        'INVALID_LOGIN_CREDENTIALS' => AppErrorCode.invalidCredentials,
        'email-already-in-use' => AppErrorCode.emailAlreadyInUse,
        'weak-password' => AppErrorCode.weakPassword,
        'too-many-requests' => AppErrorCode.tooManyRequests,
        'user-token-expired' ||
        'invalid-user-token' ||
        'user-not-found' => AppErrorCode.sessionExpired,
        'requires-recent-login' => AppErrorCode.requiresRecentLogin,
        'operation-not-allowed' => AppErrorCode.authProviderUnsupported,
        'web-context-canceled' || 'canceled' => AppErrorCode.authCancelled,
        _ => AppErrorCode.authFailed,
      }, details: error.code);
    }
    if (error is FirebaseException) {
      return AppException(switch (error.code) {
        'permission-denied' => AppErrorCode.permissionDenied,
        'unavailable' || 'deadline-exceeded' => AppErrorCode.network,
        'not-found' => AppErrorCode.notFound,
        _ => AppErrorCode.unknown,
      }, details: '${error.plugin}/${error.code}');
    }
    if (error is FirebaseFunctionsException) {
      // As Functions de convite explicam o motivo na mensagem.
      final AppErrorCode? reason = switch (error.message) {
        'invite-invalid' => AppErrorCode.inviteInvalid,
        'invite-expired' => AppErrorCode.inviteExpired,
        'invite-revoked' => AppErrorCode.inviteRevoked,
        'group-unavailable' || 'group-inactive' => AppErrorCode.groupUnavailable,
        'group-full' => AppErrorCode.groupFull,
        'already-member' => AppErrorCode.alreadyMember,
        'request-rejected' => AppErrorCode.requestRejected,
        'not-admin' => AppErrorCode.notGroupAdmin,
        'too-soon' ||
        'too-many-invites' ||
        'too-many-requests' => AppErrorCode.tooManyRequests,
        _ => null,
      };
      if (reason != null) {
        return AppException(reason, details: 'functions/${error.code}');
      }
      return AppException(switch (error.code) {
        'permission-denied' || 'unauthenticated' => AppErrorCode.permissionDenied,
        'unavailable' || 'deadline-exceeded' => AppErrorCode.network,
        'not-found' || 'failed-precondition' => AppErrorCode.notFound,
        _ => AppErrorCode.unknown,
      }, details: 'functions/${error.code}');
    }
    return AppException(AppErrorCode.unknown, details: error.toString());
  }
}
