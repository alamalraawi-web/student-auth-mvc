import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_auth_mvc/controllers/auth_controller.dart';
import 'package:student_auth_mvc/models/auth_exception.dart';
import 'package:student_auth_mvc/models/auth_requests.dart';
import 'package:student_auth_mvc/models/password_reset_challenge.dart';
import 'package:student_auth_mvc/models/user_model.dart';
import 'package:student_auth_mvc/repositories/auth_repository.dart';
import 'package:student_auth_mvc/repositories/auth_repository_impl.dart';

const _demoLogin = LoginRequest(
  identifier: 'student@example.com',
  password: 'Student123',
);

const _demoUser = UserModel(
  id: 'demo-student',
  fullName: 'الطالب التجريبي',
  academicId: '202600001',
  email: 'student@example.com',
);

void main() {
  group('AuthController state and lifecycle', () {
    test('notifies loading, then exposes the successful user', () async {
      final controller = AuthController(
        repository: AuthRepositoryImpl(latency: Duration.zero),
      );
      addTearDown(controller.dispose);
      final loadingStates = <bool>[];
      controller.addListener(() => loadingStates.add(controller.isLoading));

      expect(await controller.login(_demoLogin), isTrue);

      expect(loadingStates, <bool>[true, false]);
      expect(controller.currentUser?.academicId, '202600001');
      expect(controller.errorMessage, isNull);
    });

    test(
      'ignores a duplicate operation while a request is in flight',
      () async {
        final repository = _ControlledRepository();
        final controller = AuthController(repository: repository);
        addTearDown(controller.dispose);

        final first = controller.login(_demoLogin);
        expect(controller.isLoading, isTrue);
        expect(await controller.login(_demoLogin), isFalse);
        expect(repository.loginCalls, 1);

        repository.loginResult.complete(_demoUser);
        expect(await first, isTrue);
        expect(controller.isLoading, isFalse);
      },
    );

    test('exposes a repository error and allows it to be cleared', () async {
      final repository = _ControlledRepository();
      final controller = AuthController(repository: repository);
      addTearDown(controller.dispose);

      final result = controller.login(_demoLogin);
      repository.loginResult.completeError(
        const AuthException('بيانات تسجيل الدخول غير صحيحة.'),
      );

      expect(await result, isFalse);
      expect(controller.errorMessage, 'بيانات تسجيل الدخول غير صحيحة.');
      expect(controller.isLoading, isFalse);
      expect(controller.currentUser, isNull);
      controller.clearError();
      expect(controller.errorMessage, isNull);
    });

    test(
      'does not expose internal exception details in the interface',
      () async {
        final repository = _ControlledRepository();
        final controller = AuthController(repository: repository);
        addTearDown(controller.dispose);

        final result = controller.login(_demoLogin);
        repository.loginResult.completeError(Exception('internal-details'));

        expect(await result, isFalse);
        expect(controller.errorMessage, 'تعذّر إتمام الطلب. حاول مرة أخرى.');
        expect(controller.errorMessage, isNot(contains('internal-details')));
        expect(controller.isLoading, isFalse);
      },
    );

    test(
      'an outstanding request cannot notify a disposed controller',
      () async {
        final repository = _ControlledRepository();
        final controller = AuthController(repository: repository);
        final result = controller.login(_demoLogin);
        controller.dispose();
        repository.loginResult.complete(_demoUser);

        expect(await result, isFalse);
        expect(await controller.login(_demoLogin), isFalse);
        expect(repository.loginCalls, 1);
      },
    );

    test('remember me retains only the identifier for this app run', () async {
      final controller = AuthController(
        repository: AuthRepositoryImpl(latency: Duration.zero),
      );
      addTearDown(controller.dispose);

      expect(
        await controller.login(
          const LoginRequest(
            identifier: ' student@example.com ',
            password: 'Student123',
            rememberMe: true,
          ),
        ),
        isTrue,
      );
      controller.logout();
      expect(controller.currentUser, isNull);
      expect(controller.rememberedIdentifier, 'student@example.com');

      expect(await controller.login(_demoLogin), isTrue);
      controller.logout();
      expect(controller.rememberedIdentifier, isNull);
    });

    test('a successful password update clears the pending challenge', () async {
      final controller = AuthController(
        repository: AuthRepositoryImpl(
          latency: Duration.zero,
          generateCode: () => '123456',
        ),
      );
      addTearDown(controller.dispose);

      expect(
        await controller.sendPasswordResetCode(
          const SendPasswordResetCodeRequest(identifier: '202600001'),
        ),
        isTrue,
      );
      expect(controller.resetChallenge?.demoCode, '123456');

      expect(
        await controller.resetPassword(
          const ResetPasswordRequest(
            identifier: '202600001',
            code: '123456',
            newPassword: 'Updated123',
            confirmPassword: 'Updated123',
          ),
        ),
        isTrue,
      );
      expect(controller.resetChallenge, isNull);
      expect(controller.currentUser, isNull);
      expect(await controller.login(_demoLogin), isFalse);
      expect(
        await controller.login(
          const LoginRequest(
            identifier: 'student@example.com',
            password: 'Updated123',
          ),
        ),
        isTrue,
      );
    });
  });
}

class _ControlledRepository implements AuthRepository {
  final loginResult = Completer<UserModel>();
  int loginCalls = 0;

  @override
  Future<UserModel> login(LoginRequest request) {
    loginCalls += 1;
    return loginResult.future;
  }

  @override
  Future<UserModel> register(RegisterRequest request) {
    throw UnimplementedError('Not used by controller login tests.');
  }

  @override
  Future<PasswordResetChallenge> sendPasswordResetCode(
    SendPasswordResetCodeRequest request,
  ) {
    throw UnimplementedError('Not used by controller login tests.');
  }

  @override
  Future<void> resetPassword(ResetPasswordRequest request) {
    throw UnimplementedError('Not used by controller login tests.');
  }
}
