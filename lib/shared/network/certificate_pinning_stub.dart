import 'package:dio/dio.dart';

/// Web no-op: browsers enforce TLS certificate validation natively.
void configureCertificatePinning(
  Dio dio, {
  required List<String> pinnedSha256,
}) {}
