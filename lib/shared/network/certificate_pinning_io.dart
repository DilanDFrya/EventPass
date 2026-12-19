import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// Pins HTTPS server leaf certificates by matching their SHA-256 fingerprint
/// (hex or base64, normalized without colons/whitespace) against [pinnedSha256].
void configureCertificatePinning(
  Dio dio, {
  required List<String> pinnedSha256,
}) {
  final normalizedPins = pinnedSha256
      .map(_normalizePin)
      .where((pin) => pin.isNotEmpty)
      .toSet();

  if (normalizedPins.isEmpty) {
    return;
  }

  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () {
      final client = HttpClient();
      client.badCertificateCallback = (cert, host, port) => false;
      return client;
    },
    validateCertificate: (cert, host, port) {
      if (cert == null) return false;
      final digest = sha256.convert(cert.der);
      final hexFingerprint = _normalizePin(digest.toString());
      final b64Fingerprint = _normalizePin(base64Encode(digest.bytes));
      return normalizedPins.contains(hexFingerprint) ||
          normalizedPins.contains(b64Fingerprint);
    },
  );
}

String _normalizePin(String raw) {
  return raw.trim().replaceAll(':', '').replaceAll(' ', '').toLowerCase();
}
