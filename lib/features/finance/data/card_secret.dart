import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Cifra o número do cartão e da conta com AES-256-GCM. A chave fica no
/// armazenamento seguro do aparelho; a nuvem recebe só o texto cifrado.
abstract final class CardSecret {
  static const _name = 'card_key';
  static final _aes = AesGcm.with256bits();

  /// Trocável em testes, onde não há armazenamento seguro.
  static Future<SecretKey> Function() keyLoader = _loadKey;

  static Future<SecretKey> _loadKey() async {
    const storage = FlutterSecureStorage();
    final stored = await storage.read(key: _name);
    if (stored != null) return SecretKey(base64Decode(stored));
    final key = await _aes.newSecretKey();
    await storage.write(
      key: _name,
      value: base64Encode(await key.extractBytes()),
    );
    return key;
  }

  static Future<String> seal(String plain) async {
    final box = await _aes.encrypt(
      utf8.encode(plain),
      secretKey: await keyLoader(),
    );
    return base64Encode(box.concatenation());
  }

  static Future<String> open(String sealed) async {
    final box = SecretBox.fromConcatenation(
      base64Decode(sealed),
      nonceLength: 12,
      macLength: 16,
    );
    return utf8.decode(await _aes.decrypt(box, secretKey: await keyLoader()));
  }
}
