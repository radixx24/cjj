/// Par de tokens devueltos por `POST /api/auth/login/`.
///
/// Respuesta esperada del backend:
/// ```json
/// {
///   "access": "<jwt>",
///   "refresh": "<jwt>"
/// }
/// ```
class TokenPair {
  TokenPair({required this.access, required this.refresh});

  final String access;
  final String refresh;

  factory TokenPair.fromJson(Map<String, dynamic> json) {
    return TokenPair(
      access: json['access'] as String,
      refresh: json['refresh'] as String,
    );
  }
}
