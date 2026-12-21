import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../../models/auth_requests.dart';
import '../../models/password_reset_challenge.dart';
import '../../utils/app_routes.dart';
import '../../utils/form_validators.dart';
import '../widgets/auth_form_widgets.dart';
import '../widgets/auth_scaffold.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({
    super.key,
    required this.controller,
    required this.challenge,
  });

  final AuthController controller;
  final PasswordResetChallenge challenge;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _requestNewCode() {
    if (widget.controller.isLoading) return;
    FocusScope.of(context).unfocus();
    widget.controller.clearError();
    Navigator.of(context).pushReplacementNamed(AppRoutes.forgotPassword);
  }

  Future<void> _submit() async {
    if (widget.controller.isLoading || !_formKey.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    final succeeded = await widget.controller.resetPassword(
      ResetPasswordRequest(
        identifier: widget.challenge.identifier,
        code: _code.text,
        newPassword: _password.text,
        confirmPassword: _confirmPassword.text,
      ),
    );
    if (!mounted || !succeeded) return;
    _password.clear();
    _confirmPassword.clear();
    _code.clear();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => PopScope(
            canPop: false,
            child: AlertDialog(
              key: const ValueKey('reset.success'),
              icon: Icon(
                Icons.task_alt_rounded,
                color: Theme.of(dialogContext).colorScheme.primary,
                size: 42,
              ),
              title: const Text('تم تحديث كلمة المرور'),
              content: const Text(
                'تم تعيين كلمة المرور الجديدة بنجاح. '
                'يمكنك الآن استخدامها لتسجيل الدخول.',
              ),
              actions: [
                FilledButton(
                  key: const ValueKey('reset.success.back'),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('العودة لتسجيل الدخول'),
                ),
              ],
            ),
          ),
    );
    if (!mounted) return;
    widget.controller.clearError();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, child) {
        final isLoading = widget.controller.isLoading;
        return AuthScaffold(
          title: 'كلمة مرور جديدة',
          subtitle: 'أدخل رمز التحقق، ثم اختر كلمة مرور قوية لحسابك.',
          icon: Icons.lock_reset_rounded,
          isLoading: isLoading,
          onPop: widget.controller.clearError,
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthInfoCard(
                  title: 'رمز التحقق التجريبي',
                  message:
                      'الوجهة: ${widget.challenge.maskedDestination}\n'
                      'انسخ الرمز أدناه لإكمال التجربة. يُستخدم مرة واحدة '
                      'خلال 5 دقائق من إصداره.',
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: SelectableText(
                      widget.challenge.demoCode,
                      key: const ValueKey('reset.demoCode'),
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.headlineMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        letterSpacing: 8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                AuthErrorMessage(message: widget.controller.errorMessage),
                TextFormField(
                  key: const ValueKey('reset.code'),
                  controller: _code,
                  enabled: !isLoading,
                  validator: FormValidators.otp,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  decoration: const InputDecoration(
                    labelText: 'رمز التحقق',
                    helperText: '6 أرقام فقط (0–9).',
                    helperMaxLines: 2,
                    prefixIcon: Icon(Icons.password_rounded),
                    errorMaxLines: 3,
                  ),
                ),
                const SizedBox(height: 20),
                AuthPasswordField(
                  fieldKey: 'reset.password',
                  controller: _password,
                  label: 'كلمة المرور الجديدة',
                  enabled: !isLoading,
                  validator: FormValidators.strongPassword,
                  helperText:
                      '8 محارف على الأقل، تتضمن رقمًا وحرفًا إنجليزيًا كبيرًا.',
                  autofillHints: const [AutofillHints.newPassword],
                ),
                const SizedBox(height: 20),
                AuthPasswordField(
                  fieldKey: 'reset.confirmPassword',
                  controller: _confirmPassword,
                  label: 'تأكيد كلمة المرور الجديدة',
                  enabled: !isLoading,
                  validator:
                      (value) =>
                          FormValidators.confirmPassword(value, _password.text),
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  autofillHints: const [AutofillHints.newPassword],
                ),
                const SizedBox(height: 26),
                AuthSubmitButton(
                  key: const ValueKey('reset.submit'),
                  label: 'تحديث كلمة المرور',
                  isLoading: isLoading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
          footer: TextButton(
            key: const ValueKey('reset.resend'),
            onPressed: isLoading ? null : _requestNewCode,
            child: const Text('انتهت صلاحية الرمز؟ اطلب رمزًا جديدًا'),
          ),
        );
      },
    );
  }
}
