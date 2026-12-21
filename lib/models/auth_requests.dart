class LoginRequest {
  const LoginRequest({
    required this.identifier,
    required this.password,
    this.rememberMe = false,
  });

  final String identifier;
  final String password;
  final bool rememberMe;
}

class RegisterRequest {
  const RegisterRequest({
    required this.fullName,
    required this.academicId,
    required this.email,
    required this.password,
    required this.confirmPassword,
    required this.acceptedTerms,
  });

  final String fullName;
  final String academicId;
  final String email;
  final String password;
  final String confirmPassword;
  final bool acceptedTerms;
}

class SendPasswordResetCodeRequest {
  const SendPasswordResetCodeRequest({required this.identifier});

  final String identifier;
}

class ResetPasswordRequest {
  const ResetPasswordRequest({
    required this.identifier,
    required this.code,
    required this.newPassword,
    required this.confirmPassword,
  });

  final String identifier;
  final String code;
  final String newPassword;
  final String confirmPassword;
}
