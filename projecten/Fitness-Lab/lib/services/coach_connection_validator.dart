/// Shared validation for user-configured coach endpoints and session tokens.
///
/// Production connections must use HTTPS. Plain HTTP is accepted only for
/// explicit loopback development endpoints, never for remote hosts.
abstract final class CoachConnectionValidator {
  static bool isValidConnection(
    String endpointText,
    String token, {
    bool allowInsecureLocalhost = false,
  }) =>
      isValidEndpoint(
        endpointText,
        allowInsecureLocalhost: allowInsecureLocalhost,
      ) &&
      isValidToken(token);

  static bool isValidEndpoint(
    String endpointText, {
    bool allowInsecureLocalhost = false,
  }) {
    if (endpointText.isEmpty || endpointText.length > 512) return false;
    final endpoint = Uri.tryParse(endpointText);
    if (endpoint == null ||
        endpoint.host.isEmpty ||
        endpoint.userInfo.isNotEmpty ||
        endpoint.hasFragment ||
        endpoint.path.isEmpty) {
      return false;
    }

    final isHttps = endpoint.scheme == 'https';
    final isLocalDevelopment =
        allowInsecureLocalhost &&
        endpoint.scheme == 'http' &&
        const {'localhost', '127.0.0.1', '::1'}.contains(endpoint.host);
    return isHttps || isLocalDevelopment;
  }

  static bool isValidToken(String token) =>
      token.length >= 32 &&
      token.length <= 4096 &&
      token.trim() == token &&
      token.runes.every((rune) => rune >= 33 && rune != 127);
}
