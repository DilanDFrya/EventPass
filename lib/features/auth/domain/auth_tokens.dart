/// Pair of JWT tokens stored securely in platform-backed keystore/keychain.
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
  });

  final String accessToken;
  final String refreshToken;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AuthTokens &&
            runtimeType == other.runtimeType &&
            accessToken == other.accessToken &&
            refreshToken == other.refreshToken;
  }

  @override
  int get hashCode => Object.hash(accessToken, refreshToken);
}
