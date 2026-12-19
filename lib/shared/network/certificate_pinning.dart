import 'package:dio/dio.dart';

import 'package:eventpass/shared/network/certificate_pinning_stub.dart'
    if (dart.library.io) 'package:eventpass/shared/network/certificate_pinning_io.dart'
    as impl;

/// Configures SSL/TLS certificate pinning on supported native platforms.
/// When [pinnedSha256] is empty (e.g. local HTTP dev), pinning is skipped.
void configureCertificatePinning(
  Dio dio, {
  required List<String> pinnedSha256,
}) {
  impl.configureCertificatePinning(dio, pinnedSha256: pinnedSha256);
}
