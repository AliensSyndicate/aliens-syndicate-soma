import 'dart:async';

import 'package:flutter/foundation.dart';

import 'notification_service.dart';

/// Executa publicações de Check-in e Rastro em segundo plano sem bloquear a
/// navegação do usuário, exibindo uma notificação local de progresso e
/// atualizando a mesma notificação (mesmo ID) quando a publicação finaliza.
abstract final class PublishNotificationRunner {
  static int _nextNotificationId = 900000;

  static Future<T?> run<T>({
    required NotificationService notifications,
    required String inProgressTitle,
    required String inProgressBody,
    required String doneTitle,
    required String doneBody,
    required String failedTitle,
    required String failedBody,
    required Future<T> Function() task,
    void Function(T result)? onComplete,
  }) async {
    final int id = _nextNotificationId++;
    await notifications.show(
      id: id,
      channel: NotificationChannel.checkIns,
      title: inProgressTitle,
      body: inProgressBody,
      ongoing: true,
    );
    try {
      final T result = await task();
      await notifications.show(
        id: id,
        channel: NotificationChannel.checkIns,
        title: doneTitle,
        body: doneBody,
        ongoing: false,
      );
      onComplete?.call(result);
      return result;
    } on Object catch (e) {
      debugPrint('Background publish failed: $e');
      await notifications.show(
        id: id,
        channel: NotificationChannel.checkIns,
        title: failedTitle,
        body: failedBody,
        ongoing: false,
      );
      return null;
    }
  }
}
