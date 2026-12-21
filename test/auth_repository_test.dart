import 'package:flutter_test/flutter_test.dart';
import 'package:student_auth_mvc/models/auth_exception.dart';
import 'package:student_auth_mvc/models/auth_requests.dart';
import 'package:student_auth_mvc/repositories/auth_repository_impl.dart';

RegisterRequest registration({
  String fullName = 'طالب جديد',
  String academicId = '202600002',
  String email = 'new.student@example.edu',
  String password = 'NewStudent123',
  String? confirmPassword,
  bool acceptedTerms = true,
}) {
  return RegisterRequest(
    fullName: fullName,
    academicId: academicId,
    email: email,
    password: password,
    confirmPassword: confirmPassword ?? password,
    acceptedTerms: acceptedTerms,
  );
}

ResetPasswordRequest resetRequest({
  String identifier = 'student@example.com',
  String code = '123456',
  String password = 'Updated123',
  String? confirmation,
}) {
  return ResetPasswordRequest(
    identifier: identifier,
    code: code,
    newPassword: password,
    confirmPassword: confirmation ?? password,
  );
}

void main() {
  late DateTime now;
  late int nextCode;
  late AuthRepositoryImpl repository;

  setUp(() {
    now = DateTime.utc(2026, 1, 1, 12);
    nextCode = 123456;
    repository = AuthRepositoryImpl(
      latency: Duration.zero,
      now: () => now,
      generateCode: () => (nextCode++).toString().padLeft(6, '0'),
    );
  });

  group('login', () {
    test('demo user can sign in with email or academic ID', () async {
      final emailUser = await repository.login(
        const LoginRequest(
          identifier: ' STUDENT@EXAMPLE.COM ',
          password: 'Student123',
          rememberMe: true,
        ),
      );
      final academicUser = await repository.login(
        const LoginRequest(identifier: '202600001', password: 'Student123'),
      );
      expect(emailUser.id, academicUser.id);
      expect(emailUser.email, 'student@example.com');
      expect(emailUser.academicId, '202600001');
    });

    test('unknown account and wrong password have the same error', () async {
      Future<String> errorFor(LoginRequest request) async {
        try {
          await repository.login(request);
          fail('Expected a login failure.');
        } on AuthException catch (error) {
          return error.message;
        }
      }

      final unknown = await errorFor(
        const LoginRequest(
          identifier: 'missing@example.com',
          password: 'Student123',
        ),
      );
      final wrongPassword = await errorFor(
        const LoginRequest(
          identifier: 'student@example.com',
          password: 'WrongPassword123',
        ),
      );
      expect(unknown, wrongPassword);
    });

    test(
      'the repository enforces validation without relying on widgets',
      () async {
        await expectLater(
          repository.login(
            const LoginRequest(identifier: '1234', password: 'Student123'),
          ),
          throwsA(isA<AuthException>()),
        );
        await expectLater(
          repository.login(
            const LoginRequest(identifier: '202600001', password: '12345'),
          ),
          throwsA(isA<AuthException>()),
        );
      },
    );
  });

  group('registration', () {
    test(
      'creates a usable account and normalizes non-password fields',
      () async {
        final user = await repository.register(
          registration(
            fullName: '  طالب جديد  ',
            academicId: ' 202600002 ',
            email: '  NEW.STUDENT@EXAMPLE.EDU ',
            password: ' NewStudent123 ',
          ),
        );
        expect(user.fullName, 'طالب جديد');
        expect(user.academicId, '202600002');
        expect(user.email, 'new.student@example.edu');

        final loggedIn = await repository.login(
          const LoginRequest(
            identifier: '202600002',
            password: ' NewStudent123 ',
          ),
        );
        expect(loggedIn.id, user.id);
        await expectLater(
          repository.login(
            const LoginRequest(
              identifier: '202600002',
              password: 'NewStudent123',
            ),
          ),
          throwsA(isA<AuthException>()),
        );
      },
    );

    test('rejects duplicate email independently of letter case', () async {
      await expectLater(
        repository.register(registration(email: 'STUDENT@EXAMPLE.COM')),
        throwsA(isA<AuthException>()),
      );
    });

    test('rejects duplicate academic ID', () async {
      await expectLater(
        repository.register(registration(academicId: '202600001')),
        throwsA(isA<AuthException>()),
      );
    });

    test(
      'enforces every registration rule at the repository boundary',
      () async {
        final invalidRequests = [
          registration(fullName: 'ع'),
          registration(academicId: '12345678'),
          registration(academicId: '12345678A'),
          registration(email: 'invalid-email'),
          registration(password: 'Abcdef1'),
          registration(password: 'abcdefgh1'),
          registration(password: 'Abcdefgh'),
          registration(confirmPassword: 'Different123'),
          registration(acceptedTerms: false),
        ];
        for (final request in invalidRequests) {
          await expectLater(
            repository.register(request),
            throwsA(isA<AuthException>()),
          );
        }
        // Rejected requests must not reserve an academic ID or email.
        expect(
          (await repository.register(registration())).academicId,
          '202600002',
        );
      },
    );

    test('the optional demo account can be disabled', () async {
      final empty = AuthRepositoryImpl(
        latency: Duration.zero,
        seedDemoUser: false,
      );
      await expectLater(
        empty.login(
          const LoginRequest(identifier: '202600001', password: 'Student123'),
        ),
        throwsA(isA<AuthException>()),
      );
      await empty.register(registration());
    });
  });

  group('password reset', () {
    Future<void> sendDemoCode() async {
      await repository.sendPasswordResetCode(
        const SendPasswordResetCodeRequest(identifier: 'student@example.com'),
      );
    }

    test(
      'returns a demo delivery result with a five-minute deadline',
      () async {
        final challenge = await repository.sendPasswordResetCode(
          const SendPasswordResetCodeRequest(identifier: ' 202600001 '),
        );
        expect(challenge.identifier, '202600001');
        expect(challenge.demoCode, '123456');
        expect(challenge.expiresAt, now.add(const Duration(minutes: 5)));
        expect(challenge.maskedDestination, 's***@example.com');
      },
    );

    test(
      'unknown accounts fail clearly in the educational simulation',
      () async {
        await expectLater(
          repository.sendPasswordResetCode(
            const SendPasswordResetCodeRequest(
              identifier: 'missing@example.edu',
            ),
          ),
          throwsA(isA<AuthException>()),
        );
      },
    );

    test('requires a pending code before changing a password', () async {
      await expectLater(
        repository.resetPassword(resetRequest()),
        throwsA(isA<AuthException>()),
      );
    });

    test(
      'complete lifecycle changes the password and consumes the code',
      () async {
        final created = await repository.register(registration());
        final challenge = await repository.sendPasswordResetCode(
          SendPasswordResetCodeRequest(identifier: created.academicId),
        );
        await repository.resetPassword(
          resetRequest(identifier: created.email, code: challenge.demoCode),
        );

        await expectLater(
          repository.login(
            LoginRequest(identifier: created.email, password: 'NewStudent123'),
          ),
          throwsA(isA<AuthException>()),
        );
        final updated = await repository.login(
          LoginRequest(identifier: created.academicId, password: 'Updated123'),
        );
        expect(updated.id, created.id);
        await expectLater(
          repository.resetPassword(
            resetRequest(identifier: created.email, code: challenge.demoCode),
          ),
          throwsA(isA<AuthException>()),
        );
      },
    );

    test('the code is bound to the account that requested it', () async {
      await repository.register(registration());
      await sendDemoCode();
      await expectLater(
        repository.resetPassword(
          resetRequest(identifier: 'new.student@example.edu'),
        ),
        throwsA(isA<AuthException>()),
      );
      await repository.resetPassword(resetRequest());
    });

    test('rejects a code exactly at its expiration time', () async {
      await sendDemoCode();
      now = now.add(const Duration(minutes: 5));
      await expectLater(
        repository.resetPassword(resetRequest()),
        throwsA(isA<AuthException>()),
      );
      final user = await repository.login(
        const LoginRequest(identifier: '202600001', password: 'Student123'),
      );
      expect(user.academicId, '202600001');
    });

    test('accepts a code immediately before its expiration time', () async {
      await sendDemoCode();
      now = now.add(const Duration(minutes: 4, seconds: 59));
      await repository.resetPassword(resetRequest());
    });

    test(
      'five wrong attempts invalidate the code, including the correct value',
      () async {
        await sendDemoCode();
        for (var attempt = 0; attempt < 5; attempt += 1) {
          await expectLater(
            repository.resetPassword(resetRequest(code: '999999')),
            throwsA(isA<AuthException>()),
          );
        }
        await expectLater(
          repository.resetPassword(resetRequest()),
          throwsA(isA<AuthException>()),
        );

        final replacement = await repository.sendPasswordResetCode(
          const SendPasswordResetCodeRequest(identifier: '202600001'),
        );
        await repository.resetPassword(
          resetRequest(code: replacement.demoCode),
        );
      },
    );

    test(
      'a correct fifth attempt succeeds after four wrong attempts',
      () async {
        await sendDemoCode();
        for (var attempt = 0; attempt < 4; attempt += 1) {
          await expectLater(
            repository.resetPassword(resetRequest(code: '999999')),
            throwsA(isA<AuthException>()),
          );
        }
        await repository.resetPassword(resetRequest());
      },
    );

    test(
      'resending invalidates the previous code and resets failed attempts',
      () async {
        await sendDemoCode();
        for (var attempt = 0; attempt < 4; attempt += 1) {
          await expectLater(
            repository.resetPassword(resetRequest(code: '999999')),
            throwsA(isA<AuthException>()),
          );
        }
        final replacement = await repository.sendPasswordResetCode(
          const SendPasswordResetCodeRequest(identifier: 'student@example.com'),
        );
        expect(replacement.demoCode, isNot('123456'));
        await expectLater(
          repository.resetPassword(resetRequest(code: '123456')),
          throwsA(isA<AuthException>()),
        );
        await repository.resetPassword(
          resetRequest(code: replacement.demoCode),
        );
      },
    );

    test(
      'invalid new passwords and confirmation leave the valid code usable',
      () async {
        await sendDemoCode();
        for (final request in [
          resetRequest(password: 'weak'),
          resetRequest(password: 'lowercase123'),
          resetRequest(password: 'UppercaseOnly'),
          resetRequest(confirmation: 'Different123'),
          resetRequest(code: '12345A'),
        ]) {
          await expectLater(
            repository.resetPassword(request),
            throwsA(isA<AuthException>()),
          );
        }
        await repository.resetPassword(resetRequest());
      },
    );

    test('default generator returns a six-digit code', () async {
      final randomRepository = AuthRepositoryImpl(latency: Duration.zero);
      final challenge = await randomRepository.sendPasswordResetCode(
        const SendPasswordResetCodeRequest(identifier: 'student@example.com'),
      );
      expect(challenge.demoCode, matches(RegExp(r'^[0-9]{6}$')));
    });

    test(
      'a repeated injected code is bounded and leaves the previous code valid',
      () async {
        final fixedRepository = AuthRepositoryImpl(
          latency: Duration.zero,
          generateCode: () => '123456',
        );
        const request = SendPasswordResetCodeRequest(identifier: '202600001');
        await fixedRepository.sendPasswordResetCode(request);
        await expectLater(
          fixedRepository.sendPasswordResetCode(request),
          throwsA(isA<AuthException>()),
        );
        await fixedRepository.resetPassword(resetRequest());
      },
    );
  });
}
