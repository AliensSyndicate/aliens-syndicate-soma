import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soma/features/finance/data/card_secret.dart';

void main() {
  setUp(() async {
    final key = await AesGcm.with256bits().newSecretKey();
    CardSecret.keyLoader = () async => key;
  });

  test('Número cifrado não aparece em texto puro e volta igual', () async {
    const number = '4111111111111111';
    final sealed = await CardSecret.seal(number);
    expect(sealed.contains(number), isFalse);
    expect(await CardSecret.open(sealed), number);
  });

  test('Cada cifragem usa um nonce novo', () async {
    final a = await CardSecret.seal('4111111111111111');
    final b = await CardSecret.seal('4111111111111111');
    expect(a == b, isFalse);
  });
}
