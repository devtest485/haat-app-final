import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:uqudosdk_flutter/UqudoIdPlugin.dart';
import 'package:uqudosdk_flutter/uqudosdk_flutter.dart' as uqudo;

/// How a Uqudo capture ended.
///
/// [sessionId] is set only when it finished: it is the id the backend reads the
/// result back with, and Uqudo creates it on the device, so this is the only place
/// it can come from.
typedef UqudoCapture = ({String status, String? sessionId, String? message});

/// Runs Uqudo's own screens: the document, its chip where the phone can read it,
/// then the face.
///
/// [token] and [nonce] come from the backend. The client secret never reaches the
/// phone; the token is short-lived and good for this capture only, and the nonce is
/// written into the result so the backend can tell the result is the one it asked for.
///
/// [documentName] is the answer from the document sheet, the same names the Blink
/// capture uses.
Future<UqudoCapture> runUqudoCapture({
  required String token,
  required String? nonce,
  required String? documentName,
}) async {
  final type = _documentTypes[documentName] ?? uqudo.DocumentType.SDN_ID;

  try {
    UqudoIdPlugin.init();

    final document = uqudo.DocumentBuilder()..setDocumentType(type);

    // The backend only passes a capture unattended when the chip was read, so it is
    // read wherever the document has one and the phone can do it. Not forced: a
    // phone without NFC still finishes, and the case goes to a person instead.
    if (await UqudoIdPlugin.isReadingSupported(type)) document.enableReading();

    final enrollment = uqudo.EnrollmentBuilder()
      ..setToken(token)
      ..enableFacialRecognition()
      ..setAppearanceMode(uqudo.AppearanceMode.SYSTEM)
      ..add(document.build());

    if (nonce != null && nonce.isNotEmpty) enrollment.setNonce(nonce);

    final jws = await UqudoIdPlugin.enroll(enrollment.build());
    final sessionId = uqudoSessionId(jws);

    if (sessionId == null) {
      return (
        status: 'FAILED',
        sessionId: null,
        message: 'The verification could not be completed. You can try again.',
      );
    }

    return (status: 'OK', sessionId: sessionId, message: null);
  } on PlatformException catch (error) {
    return _failure(uqudoErrorCode(error.code));
  } catch (_) {
    return (
      status: 'FAILED',
      sessionId: null,
      message: 'The verification could not be completed. You can try again.',
    );
  }
}

const Map<String, uqudo.DocumentType> _documentTypes = {
  'passport': uqudo.DocumentType.PASSPORT,
  'nationalId': uqudo.DocumentType.SDN_ID,
  'drivingLicence': uqudo.DocumentType.SDN_DL,
};

/// The session id inside the result: the `jti` of the JWS the SDK returns.
///
/// Read without checking the signature. The phone has no reason to trust it and
/// does not: the backend fetches the result from Uqudo by this id and checks the
/// nonce there.
String? uqudoSessionId(String jws) {
  final parts = jws.split('.');
  if (parts.length != 3) return null;

  try {
    final claims = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    final jti = claims is Map<String, dynamic> ? claims['jti'] : null;

    return jti is String && jti.isNotEmpty ? jti : null;
  } catch (_) {
    return null;
  }
}

/// Uqudo's status code out of a failure.
///
/// The plugin puts a JSON object (`code`, `message`, `task`) where a plain code
/// would normally be, so the code has to be read out of it.
String uqudoErrorCode(String raw) {
  try {
    final error = jsonDecode(raw);
    if (error is Map<String, dynamic> && error['code'] is String) {
      return error['code'] as String;
    }
  } catch (_) {}

  return raw;
}

UqudoCapture _failure(String code) {
  // Backing out is a choice, not a fault, and nothing is said about it.
  if (code == 'USER_CANCEL' || code == 'USER_CANCELLED') {
    return (status: 'CANCELLED', sessionId: null, message: null);
  }

  final message = switch (code) {
    _ when code.contains('CAMERA') =>
      'HAAT needs camera access to check your ID. Allow it in your phone '
          'settings, then try again.',
    _ when code.contains('EXPIRED') =>
      'That attempt has expired. Tap Start Verification to begin a new one.',
    _ when code.contains('TOO_MANY_ATTEMPTS') =>
      'The face check did not match after several tries. Please try again in '
          'good light.',
    _ => 'The verification could not be completed. You can try again.',
  };

  return (status: 'FAILED', sessionId: null, message: message);
}
