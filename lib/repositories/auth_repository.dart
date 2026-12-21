import '../models/auth_requests.dart';
import '../models/password_reset_challenge.dart';
import '../models/user_model.dart';

/// The controller depends on this contract rather than a data implementation.
abstract class AuthRepository {
  Future<UserModel> login(LoginRequest request);

  Future<UserModel> register(RegisterRequest request);

  Future<PasswordResetChallenge> sendPasswordResetCode(
    SendPasswordResetCodeRequest request,
  );

  Future<void> resetPassword(ResetPasswordRequest request);
}
