import 'dart:convert';

/// A stand-in for a signed JWT.
///
/// The shape is deliberately JWT-like — a payload carrying subject, org, role
/// and an expiry — but there is no signature, because there is no secret worth
/// pretending about in a mock. What matters for the assignment is that the
/// token is *self-describing and expiring*: the backend can reject it purely by
/// reading it, exactly as a real service validating a JWT would, and the app
/// survives a restart without any server-side session table.
class MockToken {
  static const accessPrefix = 'mock.access.token.short_lived';
  static const refreshPrefix = 'mock.refresh.token.long_lived';

  final String subject;
  final String orgId;
  final String role;
  final DateTime expiresAt;
  final bool isRefresh;

  const MockToken({
    required this.subject,
    required this.orgId,
    required this.role,
    required this.expiresAt,
    required this.isRefresh,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  static String issue({
    required String subject,
    required String orgId,
    required String role,
    required Duration ttl,
    bool isRefresh = false,
  }) {
    final payload = base64Url.encode(utf8.encode(jsonEncode({
      'sub': subject,
      'org': orgId,
      'role': role,
      'exp': DateTime.now().add(ttl).millisecondsSinceEpoch,
      'typ': isRefresh ? 'refresh' : 'access',
    })));
    return '${isRefresh ? refreshPrefix : accessPrefix}.$payload';
  }

  /// Returns null for anything that is not a token this backend minted.
  static MockToken? tryParse(String? raw) {
    if (raw == null) return null;
    final separator = raw.lastIndexOf('.');
    if (separator < 0) return null;
    try {
      final json = jsonDecode(
        utf8.decode(base64Url.decode(raw.substring(separator + 1))),
      ) as Map<String, dynamic>;
      return MockToken(
        subject: json['sub'] as String,
        orgId: json['org'] as String,
        role: json['role'] as String,
        expiresAt: DateTime.fromMillisecondsSinceEpoch(json['exp'] as int),
        isRefresh: json['typ'] == 'refresh',
      );
    } catch (_) {
      return null;
    }
  }
}
