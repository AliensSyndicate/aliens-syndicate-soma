import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';

/// Links que abrem o app (App Links no Android, Universal Links no iOS).
abstract interface class IncomingLinks {
  /// Link que abriu o app (com o processo morto), se houver.
  Future<Uri?> initial();

  /// Links recebidos com o app já em memória.
  Stream<Uri> get stream;
}

/// Sem links (testes e plataformas sem suporte).
class NoIncomingLinks implements IncomingLinks {
  const NoIncomingLinks();

  @override
  Future<Uri?> initial() async => null;

  @override
  Stream<Uri> get stream => const Stream<Uri>.empty();
}

/// Para testes: permite simular um link chegando.
class MemoryIncomingLinks implements IncomingLinks {
  Uri? first;
  final StreamController<Uri> _controller = StreamController<Uri>.broadcast();

  void deliver(Uri uri) => _controller.add(uri);

  @override
  Future<Uri?> initial() async => first;

  @override
  Stream<Uri> get stream => _controller.stream;
}

/// `app_links` de verdade.
class PlatformIncomingLinks implements IncomingLinks {
  PlatformIncomingLinks({AppLinks? links}) : _links = links ?? AppLinks();

  final AppLinks _links;

  @override
  Future<Uri?> initial() async {
    try {
      return await _links.getInitialLink();
    } on Object catch (e) {
      debugPrint('Initial link failed: $e');
      return null;
    }
  }

  @override
  Stream<Uri> get stream => _links.uriLinkStream;
}
