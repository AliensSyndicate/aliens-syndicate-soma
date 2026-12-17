import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../data/firebase/firebase_error_mapper.dart';
import '../../domain/push/push_payload.dart';
import 'push_service.dart';

// O token de registro (getToken/onTokenRefresh) ainda é o alvo que o Admin SDK
// aceita em `messaging.sendEach`; a API nova (register/onRegistered) entrega um
// Firebase Installation ID, cujo envio direto não foi validado aqui. Por isso
// os membros marcados como obsoletos são usados de propósito.
// ignore_for_file: deprecated_member_use

/// FCM de verdade. O token vai para `users/{uid}/devices/{id}`; as Functions
/// leem esses documentos para enviar.
class FcmPushService implements PushService {
  FcmPushService({
    FirebaseMessaging? messaging,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _messaging = messaging ?? FirebaseMessaging.instance,
       _db = firestore ?? FirebaseFirestore.instance,
       _functions = functions ?? FirebaseFunctions.instance;

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;

  final StreamController<PushMessage> _foreground =
      StreamController<PushMessage>.broadcast();
  final StreamController<PushPayload> _taps =
      StreamController<PushPayload>.broadcast();
  final List<StreamSubscription<Object?>> _subs = <StreamSubscription<Object?>>[];

  String? _uid;
  String? _locale;
  String? _token;

  @override
  Stream<PushMessage> get foreground => _foreground.stream;

  @override
  Stream<PushPayload> get taps => _taps.stream;

  static String _deviceId(String token) =>
      sha256.convert(utf8.encode(token)).toString().substring(0, 32);

  DocumentReference<Map<String, dynamic>> _doc(String uid, String token) =>
      _db.doc('users/$uid/devices/${_deviceId(token)}');

  @override
  Future<void> register({required String uid, required String locale}) async {
    try {
      _uid = uid;
      _locale = locale;
      if (_subs.isEmpty) _listen();
      // iOS pede permissão aqui; no Android 13+ ela vem do fluxo de notificações.
      await _messaging.requestPermission();
      final String? token = await _messaging.getToken();
      if (token != null) await _save(uid, token);
    } on Object catch (e) {
      // Sem push o app continua funcionando (alertas locais seguem valendo).
      debugPrint('Push registration failed: $e');
    }
  }

  Future<void> _save(String uid, String token) async {
    _token = token;
    await _doc(uid, token).set(<String, Object?>{
      'token': token,
      'platform': Platform.isIOS ? 'ios' : 'android',
      'locale': _locale ?? 'en-US',
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  void _listen() {
    _subs.add(
      _messaging.onTokenRefresh.listen((String token) async {
        final String? uid = _uid;
        if (uid == null) return;
        final String? old = _token;
        try {
          await _save(uid, token);
          if (old != null && old != token) await _doc(uid, old).delete();
        } on Object catch (e) {
          debugPrint('Push token refresh failed: $e');
        }
      }),
    );
    _subs.add(
      FirebaseMessaging.onMessage.listen((RemoteMessage m) {
        final RemoteNotification? n = m.notification;
        if (n == null) return;
        _foreground.add(
          PushMessage(
            title: n.title ?? '',
            body: n.body ?? '',
            payload: PushPayload.fromData(m.data),
          ),
        );
      }),
    );
    _subs.add(
      FirebaseMessaging.onMessageOpenedApp.listen(
        (RemoteMessage m) => _taps.add(PushPayload.fromData(m.data)),
      ),
    );
    // App aberto pelo toque em uma notificação com o processo morto.
    unawaited(
      _messaging.getInitialMessage().then((RemoteMessage? m) {
        if (m != null) _taps.add(PushPayload.fromData(m.data));
      }),
    );
  }

  @override
  Future<void> unregister(String uid) async {
    try {
      final String? token = _token ?? await _messaging.getToken();
      if (token != null) await _doc(uid, token).delete();
      await _messaging.deleteToken();
    } on Object catch (e) {
      debugPrint('Push unregister failed: $e');
    } finally {
      if (_uid == uid) {
        _uid = null;
        _token = null;
      }
    }
  }

  @override
  Future<void> sendArrivedSafe({List<String>? groupIds}) async {
    try {
      await _functions.httpsCallable('arrivedSafe').call<Object?>(
        <String, dynamic>{'groupIds': ?groupIds},
      );
    } on Object catch (e) {
      throw FirebaseErrorMapper.map(e);
    }
  }
}
