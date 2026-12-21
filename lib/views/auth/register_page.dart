import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../../models/auth_requests.dart';
import '../../utils/form_validators.dart';
import '../widgets/auth_form_widgets.dart';
import '../widgets/auth_scaffold.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, required this.controller});

  final AuthController controller;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _academicId = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _acceptedTerms = false;

  @override
  void dispose() {
    _fullName.dispose();
    _academicId.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _backToLogin() {
    if (widget.controller.isLoading) return;
    FocusScope.of(context).unfocus();
    widget.controller.clearError();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _submit() async {
    if (widget.controller.isLoading || !_formKey.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    final succeeded = await widget.controller.register(
      RegisterRequest(
        fullName: _fullName.text,
        academicId: _academicId.text,
        email: _email.text,
        password: _password.text,
        confirmPassword: _confirmPassword.text,
        acceptedTerms: _acceptedTerms,
      ),
    );
    if (!mounted || !succeeded) return;
    _password.clear();
    _confirmPassword.clear();
    showAuthSuccessSnackBar(
      context,
      'تم إنشاء حسابك بنجاح. يمكنك الآن تسجيل الدخول.',
    );
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, child) {
        final isLoading = widget.controller.isLoading;
        return AuthScaffold(
          title: 'إنشاء حساب جديد',
          subtitle: 'أكمل بياناتك الأكاديمية للانضمام إلى بوابة الطالب.',
          icon: Icons.person_add_alt_1_outlined,
          isLoading: isLoading,
          onPop: widget.controller.clearError,
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthErrorMessage(message: widget.controller.errorMessage),
                  TextFormField(
                    key: const ValueKey('register.fullName'),
                    controller: _fullName,
                    enabled: !isLoading,
                    validator: FormValidators.fullName,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    decoration: const InputDecoration(
                      labelText: 'الاسم الكامل',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                      helperText: 'ثلاثة محارف على الأقل.',
                      helperMaxLines: 2,
                      errorMaxLines: 3,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    key: const ValueKey('register.academicId'),
                    controller: _academicId,
                    enabled: !isLoading,
                    validator: FormValidators.academicId,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'الرقم الأكاديمي',
                      prefixIcon: Icon(Icons.badge_outlined),
                      helperText: 'من 9 إلى 10 أرقام (0–9).',
                      helperMaxLines: 2,
                      errorMaxLines: 3,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    key: const ValueKey('register.email'),
                    controller: _email,
                    enabled: !isLoading,
                    validator: FormValidators.email,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'البريد الجامعي',
                      hintText: 'student@example.com',
                      hintTextDirection: TextDirection.ltr,
                      prefixIcon: Icon(Icons.alternate_email_rounded),
                      errorMaxLines: 3,
                    ),
                  ),
                  const SizedBox(height: 20),
                  AuthPasswordField(
                    fieldKey: 'register.password',
                    controller: _password,
                    label: 'كلمة المرور',
                    enabled: !isLoading,
                    validator: FormValidators.strongPassword,
                    helperText:
                        '8 محارف على الأقل، تتضمن رقمًا وحرفًا إنجليزيًا كبيرًا.',
                    autofillHints: const [AutofillHints.newPassword],
                  ),
                  const SizedBox(height: 20),
                  AuthPasswordField(
                    fieldKey: 'register.confirmPassword',
                    controller: _confirmPassword,
                    label: 'تأكيد كلمة المرور',
                    enabled: !isLoading,
                    validator:
                        (value) => FormValidators.confirmPassword(
                          value,
                          _password.text,
                        ),
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    autofillHints: const [AutofillHints.newPassword],
                  ),
                  const SizedBox(height: 14),
                  FormField<bool>(
                    initialValue: false,
                    validator: FormValidators.acceptedTerms,
                    builder: (field) {
                      final errorColor = Theme.of(context).colorScheme.error;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          CheckboxListTile(
                            key: const ValueKey('register.terms'),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Text(
                              'أوافق على اللوائح والشروط الأكاديمية',
                            ),
                            value: field.value ?? false,
                            isError: field.hasError,
                            onChanged:
                                isLoading
                                    ? null
                                    : (value) {
                                      _acceptedTerms = value ?? false;
                                      field.didChange(_acceptedTerms);
                                    },
                          ),
                          if (field.hasError)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: 16,
                                end: 16,
                                bottom: 8,
                              ),
                              child: Semantics(
                                liveRegion: true,
                                child: Text(
                                  field.errorText!,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: errorColor),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  AuthSubmitButton(
                    key: const ValueKey('register.submit'),
                    label: 'إنشاء الحساب',
                    isLoading: isLoading,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
          footer: TextButton(
            key: const ValueKey('register.back'),
            onPressed: isLoading ? null : _backToLogin,
            child: const Text('لديك حساب؟ العودة لتسجيل الدخول'),
          ),
        );
      },
    );
  }
}
