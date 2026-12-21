import 'dart:math';

import '../models/auth_exception.dart';
import '../models/auth_requests.dart';
import '../models/password_reset_challenge.dart';
import '../models/user_model.dart';
import '../utils/form_validators.dart';
import 'auth_repository.dart';

/// In-memory network simulation for the assignment.
///
/// Nothing is persisted or sent by email. Credentials are private mock records,
/// and demo OTPs are exposed deliberately so the four-screen flow is testable.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    this.latency = const Duration(milliseconds: 650),
    bool seedDemoUser = true,
    DateTime Function()? now,
    String Function()? generateCode,
  }) : _now = now ?? DateTime.now,
       _generateCode = generateCode ?? _randomCode {
    if (latency.isNegative) {
      throw ArgumentError.value(latency, 'latency', 'Must not be negative.');
    }
    if (seedDemoUser) {
      const user = UserModel(
        id: 'demo-student',
        fullName: 'الطالب التجريبي',
        academicId: '202600001',
        email: 'student@example.com',
      );
      _accounts[user.id] = _AccountRecord(user, 'Student123');
    }
  }

  static const Duration resetCodeLifetime = Duration(minutes: 5);
  static const int maxResetAttempts = 5;
  static const String _invalidCredentials = 'بيانات تسجيل الدخول غير صحيحة.';

  final Duration latency;
  final DateTime Function() _now;
  final String Function() _generateCode;
  final Map<String, _AccountRecord> _accounts = {};
  final Map<String, _ResetRecord> _resetRequests = {};
  final Map<String, String> _lastResetCodes = {};
  int _nextUserId = 1;

  @override
  Future<UserModel> login(LoginRequest request) async {
    await Future<void>.delayed(latency);
    _validate([
      FormValidators.identifier(request.identifier),
      FormValidators.loginPassword(request.password),
    ]);
    final account = _findAccount(request.identifier);
    if (account == null || account.password != request.password) {
      throw const AuthException(_invalidCredentials);
    }
    return account.user;
  }

  @override
  Future<UserModel> register(RegisterRequest request) async {
    await Future<void>.delayed(latency);
    _validate([
      FormValidators.fullName(request.fullName),
      FormValidators.academicId(request.academicId),
      FormValidators.email(request.email),
      FormValidators.strongPassword(request.password),
      FormValidators.confirmPassword(request.confirmPassword, request.password),
      FormValidators.acceptedTerms(request.acceptedTerms),
    ]);

    final academicId = request.academicId.trim();
    final email = request.email.trim().toLowerCase();
    if (_accounts.values.any((account) => account.user.email == email)) {
      throw const AuthException('البريد الإلكتروني مستخدم في حساب آخر.');
    }
    if (_accounts.values.any(
      (account) => account.user.academicId == academicId,
    )) {
      throw const AuthException('الرقم الأكاديمي مستخدم في حساب آخر.');
    }

    final user = UserModel(
      id: 'student-${_nextUserId++}',
      fullName: request.fullName.trim(),
      academicId: academicId,
      email: email,
    );
    _accounts[user.id] = _AccountRecord(user, request.password);
    return user;
  }

  @override
  Future<PasswordResetChallenge> sendPasswordResetCode(
    SendPasswordResetCodeRequest request,
  ) async {
    await Future<void>.delayed(latency);
    _validate([FormValidators.identifier(request.identifier)]);
    final account = _findAccount(request.identifier);
    if (account == null) {
      throw const AuthException(
        'لا يوجد حساب بهذا البريد أو الرقم الأكاديمي في المحاكاة.',
      );
    }

    final code = _newResetCode(account.user.id);
    final expiresAt = _now().add(resetCodeLifetime);
    _resetRequests[account.user.id] = _ResetRecord(code, expiresAt);
    _lastResetCodes[account.user.id] = code;

    return PasswordResetChallenge(
      identifier: request.identifier.trim().toLowerCase(),
      demoCode: code,
      expiresAt: expiresAt,
      maskedDestination: _maskEmail(account.user.email),
    );
  }

  @override
  Future<void> resetPassword(ResetPasswordRequest request) async {
    await Future<void>.delayed(latency);
    _validate([
      FormValidators.identifier(request.identifier),
      FormValidators.otp(request.code),
      FormValidators.strongPassword(request.newPassword),
      FormValidators.confirmPassword(
        request.confirmPassword,
        request.newPassword,
      ),
    ]);

    final account = _findAccount(request.identifier);
    if (account == null) {
      throw const AuthException('الحساب غير موجود في المحاكاة.');
    }
    final pending = _resetRequests[account.user.id];
    if (pending == null) {
      throw const AuthException('اطلب رمز تحقق جديدًا قبل تعيين كلمة المرور.');
    }
    if (!_now().isBefore(pending.expiresAt)) {
      _resetRequests.remove(account.user.id);
      throw const AuthException('انتهت صلاحية رمز التحقق. اطلب رمزًا جديدًا.');
    }
    if (pending.code != request.code.trim()) {
      pending.failedAttempts += 1;
      if (pending.failedAttempts >= maxResetAttempts) {
        _resetRequests.remove(account.user.id);
        throw const AuthException(
          'تم تجاوز 5 محاولات خاطئة. اطلب رمز تحقق جديدًا.',
        );
      }
      final remaining = maxResetAttempts - pending.failedAttempts;
      throw AuthException(
        'رمز التحقق غير صحيح. المحاولات المتبقية: $remaining.',
      );
    }

    account.password = request.newPassword;
    _resetRequests.remove(account.user.id);
  }

  _AccountRecord? _findAccount(String identifier) {
    final normalized = identifier.trim().toLowerCase();
    for (final account in _accounts.values) {
      if (account.user.email == normalized ||
          account.user.academicId == normalized) {
        return account;
      }
    }
    return null;
  }

  String _newResetCode(String accountId) {
    // A bounded retry handles a repeated draw and a faulty injected generator.
    for (var attempt = 0; attempt < 10; attempt += 1) {
      final code = _generateCode();
      if (FormValidators.otp(code) != null || code.trim() != code) {
        throw const AuthException('تعذر إنشاء رمز تحقق صالح. حاول مجددًا.');
      }
      if (code != _lastResetCodes[accountId]) {
        return code;
      }
    }
    throw const AuthException('تعذر إنشاء رمز جديد مختلف. حاول مجددًا.');
  }

  static String _randomCode() {
    return Random.secure().nextInt(1000000).toString().padLeft(6, '0');
  }

  static String _maskEmail(String email) {
    final parts = email.split('@');
    return '${parts.first.substring(0, 1)}***@${parts.last}';
  }

  static void _validate(Iterable<String?> errors) {
    for (final error in errors) {
      if (error != null) {
        throw AuthException(error);
      }
    }
  }
}

class _AccountRecord {
  _AccountRecord(this.user, this.password);

  final UserModel user;
  String password;
}

class _ResetRecord {
  _ResetRecord(this.code, this.expiresAt);

  final String code;
  final DateTime expiresAt;
  int failedAttempts = 0;
}
