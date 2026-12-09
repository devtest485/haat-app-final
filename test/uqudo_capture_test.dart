import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:haat/custom_code/kyc_api.dart';
import 'package:haat/custom_code/uqudo_capture.dart';

String _part(Map<String, dynamic> json) =>
    base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');

void main() {
  group('uqudoSessionId', () {
    test('reads the jti of the result', () {
      final jws = '${_part({'alg': 'RS256'})}.'
          '${_part({
            'jti': '6f1c2a3b-0d4e-4f5a-9b8c-7d6e5f4a3b2c',
            'data': {}
          })}'
          '.signature';

      expect(uqudoSessionId(jws), '6f1c2a3b-0d4e-4f5a-9b8c-7d6e5f4a3b2c');
    });

    test('gives nothing for a result without one, or not a JWS at all', () {
      expect(uqudoSessionId('${_part({})}.${_part({'data': {}})}.sig'), isNull);
      expect(uqudoSessionId('not-a-jws'), isNull);
      expect(uqudoSessionId('a.%%%.c'), isNull);
    });
  });

  test('reads the status code out of the plugin error', () {
    expect(
      uqudoErrorCode(
        '{"code":"USER_CANCEL","message":"User canceled","task":"SCAN"}',
      ),
      'USER_CANCEL',
    );
    expect(uqudoErrorCode('UNEXPECTED_ERROR'), 'UNEXPECTED_ERROR');
  });

  group('KycProviderSession', () {
    test('knows a Uqudo session and keeps its nonce', () {
      final session = KycProviderSession.fromData({
        'provider': 'uqudo',
        'sessionToken': 'token',
        'baseUrl': '',
        'sdkBaseUrl': null,
        'nonce': 'n-1',
      });

      expect(session.isUqudo, isTrue);
      expect(session.nonce, 'n-1');
    });

    test('takes silence to mean Blink, as a backend before Uqudo sends', () {
      final session = KycProviderSession.fromData({
        'sessionToken': 'token',
        'baseUrl': 'https://kyc.example',
      });

      expect(session.isUqudo, isFalse);
      expect(session.nonce, isNull);
    });
  });
}
