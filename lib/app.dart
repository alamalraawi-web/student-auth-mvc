import 'package:flutter/material.dart';

import 'controllers/auth_controller.dart';
import 'models/password_reset_challenge.dart';
import 'repositories/auth_repository.dart';
import 'repositories/auth_repository_impl.dart';
import 'utils/app_routes.dart';
import 'utils/app_theme.dart';
import 'views/auth/forgot_password_page.dart';
import 'views/auth/login_page.dart';
import 'views/auth/register_page.dart';
import 'views/auth/reset_password_page.dart';

/// The composition root: the only UI layer that constructs a repository.
/// Tests can inject a deterministic repository through the same public seam.
class StudentAuthApp extends StatefulWidget {
  const StudentAuthApp({super.key, this.repository});

  final AuthRepository? repository;

  @override
  State<StudentAuthApp> createState() => _StudentAuthAppState();
}

class _StudentAuthAppState extends State<StudentAuthApp> {
  late final AuthController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AuthController(
      repository: widget.repository ?? AuthRepositoryImpl(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Route<void> _route(RouteSettings settings) {
    final Widget page;
    switch (settings.name) {
      case AppRoutes.register:
        page = RegisterPage(controller: _controller);
      case AppRoutes.forgotPassword:
        page = ForgotPasswordPage(controller: _controller);
      case AppRoutes.resetPassword:
        final challenge = settings.arguments;
        page =
            challenge is PasswordResetChallenge
                ? ResetPasswordPage(
                  controller: _controller,
                  challenge: challenge,
                )
                : ForgotPasswordPage(controller: _controller);
      case AppRoutes.login:
      default:
        page = LoginPage(controller: _controller);
    }
    return MaterialPageRoute<void>(settings: settings, builder: (_) => page);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'بوابة الطالب',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.login,
      // Avoid an extra implicit '/' route beneath the login screen.
      onGenerateInitialRoutes:
          (_) => <Route<void>>[
            _route(const RouteSettings(name: AppRoutes.login)),
          ],
      onGenerateRoute: _route,
      builder:
          (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
    );
  }
}
