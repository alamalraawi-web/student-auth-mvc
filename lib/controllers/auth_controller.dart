import 'package:flutter/foundation.dart';

import '../models/auth_exception.dart';
import '../models/auth_requests.dart';
import '../models/password_reset_challenge.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

/// Owns authentication state. Navigation, forms, and messages belong to Views.
class AuthController extends ChangeNotifier {
  AuthController({required AuthRepository repository})
    : _repository = repository;

  final AuthRepository _repository;
  bool _isLoading = false;
  bool _disposed = false;
  String? _errorMessage;
  String? _rememberedIdentifier;
  UserModel? _currentUser;
  PasswordResetChallenge? _resetChallenge;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get rememberedIdentifier => _rememberedIdentifier;
  UserModel? get currentUser => _currentUser;
  PasswordResetChallenge? get resetChallenge => _resetChallenge;

  Future<bool> login(LoginRequest request) {
    return _run<UserModel>(
      operation: () => _repository.login(request),
      before: () => _currentUser = null,
      accept: (user) {
        _currentUser = user;
        // This simulation remembers only the identifier during this app run.
        // Passwords are never kept by the controller or written to disk.
        _rememberedIdentifier =
            request.rememberMe ? request.identifier.trim() : null;
      },
    );
  }

  Future<bool> register(RegisterRequest request) {
    return _run<UserModel>(
      operation: () => _repository.register(request),
      accept: (_) => _currentUser = null,
    );
  }

  Future<bool> sendPasswordResetCode(SendPasswordResetCodeRequest request) {
    return _run<PasswordResetChallenge>(
      before: () => _resetChallenge = null,
      operation: () => _repository.sendPasswordResetCode(request),
      accept: (challenge) => _resetChallenge = challenge,
    );
  }

  Future<bool> resetPassword(ResetPasswordRequest request) {
    return _run<void>(
      operation: () => _repository.resetPassword(request),
      accept: (_) {
        _resetChallenge = null;
        _currentUser = null;
      },
    );
  }

  Future<bool> _run<T>({
    required Future<T> Function() operation,
    required void Function(T value) accept,
    VoidCallback? before,
  }) async {
    if (_isLoading || _disposed) {
      return false;
    }
    _isLoading = true;
    _errorMessage = null;
    before?.call();
    notifyListeners();
    try {
      final result = await operation();
      if (_disposed) {
        return false;
      }
      accept(result);
      return true;
    } on AuthException catch (error) {
      if (!_disposed) {
        _errorMessage = error.message;
      }
      return false;
    } on Exception {
      if (!_disposed) {
        _errorMessage = 'تعذّر إتمام الطلب. حاول مرة أخرى.';
      }
      return false;
    } finally {
      _isLoading = false;
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  void clearError() {
    if (_disposed || _errorMessage == null) {
      return;
    }
    _errorMessage = null;
    notifyListeners();
  }

  void logout() {
    if (_disposed || _isLoading) {
      return;
    }
    _currentUser = null;
    _resetChallenge = null;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
