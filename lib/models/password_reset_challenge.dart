/// A simulated delivery result. [demoCode] exists for this assignment only.
class PasswordResetChallenge {
  const PasswordResetChallenge({
    required this.identifier,
    required this.demoCode,
    required this.expiresAt,
    required this.maskedDestination,
  });

  final String identifier;
  final String demoCode;
  final DateTime expiresAt;
  final String maskedDestination;
}
