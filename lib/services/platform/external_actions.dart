import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utils/geo.dart';

abstract interface class ExternalActions {
  Future<void> shareText(String text);

  Future<bool> openDirections(GeoCoordinate destination);

  Future<bool> call(String phone);

  Future<bool> sendSms(List<String> phones, String body);

  /// Abre um endereço no navegador/app externo (ex.: gerenciar assinatura na loja).
  Future<bool> openUrl(String url);
}

class PlatformExternalActions implements ExternalActions {
  const PlatformExternalActions();

  @override
  Future<void> shareText(String text) async {
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } on Object catch (e) {
      debugPrint('Share failed: $e');
    }
  }

  @override
  Future<bool> openDirections(GeoCoordinate d) {
    final Uri uri = defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS
        ? Uri.parse('https://maps.apple.com/?daddr=${d.latitude},${d.longitude}')
        : Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${d.latitude},${d.longitude}');
    return _launch(uri);
  }

  @override
  Future<bool> call(String phone) => _launch(Uri(scheme: 'tel', path: phone));

  @override
  Future<bool> sendSms(List<String> phones, String body) => _launch(
        Uri(scheme: 'sms', path: phones.join(','), queryParameters: <String, String>{'body': body}),
      );

  @override
  Future<bool> openUrl(String url) {
    final Uri? uri = Uri.tryParse(url);
    return uri == null ? Future<bool>.value(false) : _launch(uri);
  }

  Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object catch (e) {
      debugPrint('Launch failed: $e');
      return false;
    }
  }
}

class RecordingExternalActions implements ExternalActions {
  final List<String> log = <String>[];

  @override
  Future<void> shareText(String text) async => log.add('share:$text');

  @override
  Future<bool> openDirections(GeoCoordinate destination) async {
    log.add('directions:$destination');
    return true;
  }

  @override
  Future<bool> call(String phone) async {
    log.add('call:$phone');
    return true;
  }

  @override
  Future<bool> sendSms(List<String> phones, String body) async {
    log.add('sms:${phones.join(',')}');
    return true;
  }

  @override
  Future<bool> openUrl(String url) async {
    log.add('url:$url');
    return true;
  }
}
