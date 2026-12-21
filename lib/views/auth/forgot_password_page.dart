import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../../models/auth_requests.dart';
import '../../utils/app_routes.dart';
import '../../utils/form_validators.dart';
import '../widgets/auth_form_widgets.dart';
import '../widgets/auth_scaffold.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key, required this.controller});

  final AuthController controller;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _identifier;

  @override
  void initState() {
    super.initState();
    _identifier = TextEditingController(
      text: widget.controller.rememberedIdentifier ?? '',
    );
  }

  @override
  void dispose() {
    _identifier.dispose();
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
    final succeeded = await widget.controller.sendPasswordResetCode(
      SendPasswordResetCodeRequest(identifier: _identifier.text),
    );
    if (!mounted || !succeeded) return;
    final challenge = widget.controller.resetChallenge;
    if (challenge == null) return;
    showAuthSuccessSnackBar(
      context,
      'تم إرسال رمز التحقق بنجاح (محاكاة تعليمية).',
    );
    Navigator.of(
      context,
    ).pushReplacementNamed(AppRoutes.resetPassword, arguments: challenge);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, child) {
        final isLoading = widget.controller.isLoading;
        return AuthScaffold(
          title: 'استعادة كلمة المرور',
          subtitle: 'سنساعدك على استعادة الوصول إلى حسابك الأكاديمي.',
          icon: Icons.mark_email_read_outlined,
          isLoading: isLoading,
          onPop: widget.controller.clearError,
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AuthInfoCard(
                  title: 'كيف تستعيد حسابك؟',
                  message:
                      'أدخل البريد أو الرقم الأكاديمي المسجّل. سننشئ رمز تحقق '
                      'من 6 أرقام، صالحًا لمدة 5 دقائق. في هذا النموذج التعليمي '
                      'يظهر الرمز في الخطوة التالية، ولا يُرسل بريد فعلي.',
                ),
                const SizedBox(height: 24),
                AuthErrorMessage(message: widget.controller.errorMessage),
                TextFormField(
                  key: const ValueKey('forgot.identifier'),
                  controller: _identifier,
                  enabled: !isLoading,
                  validator: FormValidators.identifier,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'البريد أو الرقم الأكاديمي',
                    hintText: 'student@example.com',
                    hintTextDirection: TextDirection.ltr,
                    prefixIcon: Icon(Icons.alternate_email_rounded),
                    errorMaxLines: 3,
                  ),
                ),
                const SizedBox(height: 24),
                AuthSubmitButton(
                  key: const ValueKey('forgot.submit'),
                  label: 'إرسال رمز التحقق',
                  isLoading: isLoading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
          footer: TextButton(
            key: const ValueKey('forgot.back'),
            onPressed: isLoading ? null : _backToLogin,
            child: const Text('العودة لتسجيل الدخول'),
          ),
        );
      },
    );
  }
}
