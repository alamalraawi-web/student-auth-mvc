/// A repository error that is safe to explain in the assignment interface.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
