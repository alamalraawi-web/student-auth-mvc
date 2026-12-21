import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_auth_mvc/app.dart';
import 'package:student_auth_mvc/repositories/auth_repository_impl.dart';

Finder _key(String value) => find.byKey(ValueKey<String>(value));

Future<void> _tap(WidgetTester tester, String key) async {
  final target = _key(key);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String key, String value) async {
  final target = _key(key);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.enterText(target, value);
  await tester.pump();
}

Future<void> _startApp(
  WidgetTester tester, {
  Duration latency = Duration.zero,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    StudentAuthApp(
      repository: AuthRepositoryImpl(
        latency: latency,
        seedDemoUser: false,
        generateCode: () => '123456',
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _fillRegistration(
  WidgetTester tester, {
  String confirmation = 'Student123',
}) async {
  await _type(tester, 'register.fullName', 'طالب الاختبار');
  await _type(tester, 'register.academicId', '202612345');
  await _type(tester, 'register.email', 'new.student@example.com');
  await _type(tester, 'register.password', 'Student123');
  await _type(tester, 'register.confirmPassword', confirmation);
}

Future<void> _login(
  WidgetTester tester, {
  required String identifier,
  required String password,
}) async {
  await _type(tester, 'login.identifier', identifier);
  await _type(tester, 'login.password', password);
  await _tap(tester, 'login.submit');
}

void main() {
  testWidgets('empty login is rejected by both form validators', (
    tester,
  ) async {
    await _startApp(tester);

    await _tap(tester, 'login.submit');

    expect(
      tester.state<FormFieldState<String>>(_key('login.identifier')).hasError,
      isTrue,
    );
    expect(
      tester.state<FormFieldState<String>>(_key('login.password')).hasError,
      isTrue,
    );
    expect(_key('login.success'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('password visibility can be toggled without changing its text', (
    tester,
  ) async {
    await _startApp(tester);
    await _type(tester, 'login.password', 'Student123');

    final passwordField = find.descendant(
      of: _key('login.password'),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(passwordField).obscureText, isTrue);

    await _tap(tester, 'login.password.toggle');
    expect(tester.widget<TextField>(passwordField).obscureText, isFalse);
    expect(
      tester.widget<TextFormField>(_key('login.password')).controller!.text,
      'Student123',
    );

    await _tap(tester, 'login.password.toggle');
    expect(tester.widget<TextField>(passwordField).obscureText, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login shows loading and disables repeated submissions', (
    tester,
  ) async {
    await _startApp(tester, latency: const Duration(seconds: 1));
    await _type(tester, 'login.identifier', '12345');
    await _type(tester, 'login.password', '123456');
    await tester.ensureVisible(_key('login.submit'));
    await tester.pumpAndSettle();

    await tester.tap(_key('login.submit'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final button = find.descendant(
      of: _key('login.submit'),
      matching: find.byType(FilledButton),
    );
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(
      tester.widget<TextFormField>(_key('login.identifier')).enabled,
      isFalse,
    );

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    expect(_key('auth.error'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'registration requires consent even when every text field is valid',
    (tester) async {
      await _startApp(tester);
      await _tap(tester, 'login.register');
      await _fillRegistration(tester);

      await _tap(tester, 'register.submit');

      final termsField = find.byWidgetPredicate(
        (widget) => widget is FormField<bool>,
      );
      expect(tester.state<FormFieldState<bool>>(termsField).hasError, isTrue);
      expect(_key('register.submit'), findsOneWidget);
      expect(_key('login.submit'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'registration rejects a confirmation that differs from the password',
    (tester) async {
      await _startApp(tester);
      await _tap(tester, 'login.register');
      await _fillRegistration(tester, confirmation: 'Different123');
      await _tap(tester, 'register.terms');

      await _tap(tester, 'register.submit');

      expect(
        tester
            .state<FormFieldState<String>>(_key('register.confirmPassword'))
            .hasError,
        isTrue,
      );
      expect(_key('register.submit'), findsOneWidget);
      expect(_key('login.submit'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'register, login, remember, recover, reset and use the new password',
    (tester) async {
      await _startApp(tester);

      // Register a new account through the actual form and consent field.
      await _tap(tester, 'login.register');
      await _fillRegistration(tester);
      await _tap(tester, 'register.terms');
      await _tap(tester, 'register.submit');
      expect(_key('login.submit'), findsOneWidget);

      // The newly registered email authenticates; remember-me keeps only the ID.
      await _type(tester, 'login.identifier', 'new.student@example.com');
      await _type(tester, 'login.password', 'Student123');
      await _tap(tester, 'login.remember');
      await _tap(tester, 'login.submit');
      expect(_key('login.success'), findsOneWidget);
      await _tap(tester, 'login.logout');
      expect(
        tester.widget<TextFormField>(_key('login.identifier')).controller!.text,
        'new.student@example.com',
      );
      expect(
        tester.widget<TextFormField>(_key('login.password')).controller!.text,
        isEmpty,
      );

      // Recovery accepts the academic ID of that same account and opens reset.
      await _tap(tester, 'login.forgot');
      await _type(tester, 'forgot.identifier', '202612345');
      await _tap(tester, 'forgot.submit');
      expect(_key('reset.code'), findsOneWidget);
      expect(
        tester.widget<SelectableText>(_key('reset.demoCode')).data,
        '123456',
      );

      // Invalid OTP shape and mismatched passwords never leave the reset form.
      await _type(tester, 'reset.code', '12345');
      await _type(tester, 'reset.password', 'Updated456');
      await _type(tester, 'reset.confirmPassword', 'Updated789');
      await _tap(tester, 'reset.submit');
      expect(
        tester.state<FormFieldState<String>>(_key('reset.code')).hasError,
        isTrue,
      );
      expect(
        tester
            .state<FormFieldState<String>>(_key('reset.confirmPassword'))
            .hasError,
        isTrue,
      );
      expect(_key('reset.success'), findsNothing);

      await _type(tester, 'reset.code', '123456');
      await _type(tester, 'reset.confirmPassword', 'Updated456');
      await _tap(tester, 'reset.submit');
      expect(_key('reset.success'), findsOneWidget);
      await _tap(tester, 'reset.success.back');
      expect(_key('login.submit'), findsOneWidget);

      // A successful reset changes the repository, not merely the displayed UI.
      await _login(tester, identifier: '202612345', password: 'Student123');
      expect(_key('login.success'), findsNothing);
      expect(_key('auth.error'), findsOneWidget);

      await _login(tester, identifier: '202612345', password: 'Updated456');
      expect(_key('login.success'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
