import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../../models/auth_requests.dart';
import '../../utils/app_routes.dart';
import '../../utils/form_validators.dart';
import '../widgets/auth_form_widgets.dart';
import '../widgets/auth_scaffold.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.controller});

  final AuthController controller;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _identifier;
  final _password = TextEditingController();
  bool _rememberMe = false;

  @override
  void initState() {
    super.initState();
    _identifier = TextEditingController(
      text: widget.controller.rememberedIdentifier ?? '',
    );
    _rememberMe = widget.controller.rememberedIdentifier != null;
  }

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _openPage(String route) async {
    if (widget.controller.isLoading) return;
    FocusScope.of(context).unfocus();
    widget.controller.clearError();
    _password.clear();
    await Navigator.of(context).pushNamed(route);
    if (!mounted) return;
    widget.controller.clearError();
    if (widget.controller.rememberedIdentifier case final String identifier) {
      _identifier.text = identifier;
      setState(() => _rememberMe = true);
    }
  }

  Future<void> _submit() async {
    if (widget.controller.isLoading || !_formKey.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    final succeeded = await widget.controller.login(
      LoginRequest(
        identifier: _identifier.text,
        password: _password.text,
        rememberMe: _rememberMe,
      ),
    );
    if (!mounted || !succeeded) return;
    _password.clear();
    final user = widget.controller.currentUser;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => PopScope(
            canPop: false,
            child: AlertDialog(
              key: const ValueKey('login.success'),
              icon: Icon(
                Icons.check_circle_outline,
                color: Theme.of(dialogContext).colorScheme.primary,
                size: 42,
              ),
              title: const Text('تم تسجيل الدخول بنجاح'),
              content: Text(
                'أهلًا ${user?.fullName ?? 'بك'}!\n'
                'تم التحقق من حسابك الأكاديمي بنجاح.',
              ),
              actions: [
                FilledButton(
                  key: const ValueKey('login.logout'),
                  onPressed: () {
                    widget.controller.logout();
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('تسجيل الخروج'),
                ),
              ],
            ),
          ),
    );
    if (!mounted) return;
    _formKey.currentState!.reset();
    _identifier.text = widget.controller.rememberedIdentifier ?? '';
    _password.clear();
    setState(() {
      _rememberMe = widget.controller.rememberedIdentifier != null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, child) {
        final isLoading = widget.controller.isLoading;
        return AuthScaffold(
          title: 'تسجيل الدخول',
          subtitle: 'أهلًا بعودتك. أدخل بياناتك للوصول إلى حسابك الأكاديمي.',
          icon: Icons.login_rounded,
          isLoading: isLoading,
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthErrorMessage(message: widget.controller.errorMessage),
                  TextFormField(
                    key: const ValueKey('login.identifier'),
                    controller: _identifier,
                    enabled: !isLoading,
                    validator: FormValidators.identifier,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.username],
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'الرقم الأكاديمي أو البريد',
                      hintText: 'student@example.com',
                      hintTextDirection: TextDirection.ltr,
                      prefixIcon: Icon(Icons.person_outline_rounded),
                      errorMaxLines: 3,
                    ),
                  ),
                  const SizedBox(height: 20),
                  AuthPasswordField(
                    fieldKey: 'login.password',
                    controller: _password,
                    label: 'كلمة المرور',
                    enabled: !isLoading,
                    validator: FormValidators.loginPassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 142,
                        child: CheckboxListTile(
                          key: const ValueKey('login.remember'),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text('تذكرني'),
                          value: _rememberMe,
                          onChanged:
                              isLoading
                                  ? null
                                  : (value) => setState(
                                    () => _rememberMe = value ?? false,
                                  ),
                        ),
                      ),
                      TextButton(
                        key: const ValueKey('login.forgot'),
                        onPressed:
                            isLoading
                                ? null
                                : () => _openPage(AppRoutes.forgotPassword),
                        child: const Text('نسيت كلمة المرور؟'),
                      ),
                    ],
                  ),
                  Text(
                    'يحفظ «تذكرني» المعرّف خلال تشغيل التطبيق الحالي.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 24),
                  AuthSubmitButton(
                    key: const ValueKey('login.submit'),
                    label: 'تسجيل الدخول',
                    isLoading: isLoading,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
          footer: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('ليس لديك حساب؟'),
              TextButton(
                key: const ValueKey('login.register'),
                onPressed:
                    isLoading ? null : () => _openPage(AppRoutes.register),
                child: const Text('إنشاء حساب جديد'),
              ),
            ],
          ),
        );
      },
    );
  }
}
