/// Form rules shared by the views and repository, with no Flutter dependency.
class FormValidators {
  FormValidators._();

  static final RegExp _digits = RegExp(r'^[0-9]+$');
  static final RegExp _academicId = RegExp(r'^[0-9]{9,10}$');
  static final RegExp _otp = RegExp(r'^[0-9]{6}$');
  static final RegExp _number = RegExp(r'[0-9]');
  static final RegExp _capitalLetter = RegExp(r'[A-Z]');
  static final RegExp _email = RegExp(
    r'^[A-Za-z0-9._%+\-]+@'
    r'[A-Za-z0-9](?:[A-Za-z0-9\-]*[A-Za-z0-9])?'
    r'(?:\.[A-Za-z0-9](?:[A-Za-z0-9\-]*[A-Za-z0-9])?)*'
    r'\.[A-Za-z]{2,}$',
  );

  static String? identifier(String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) {
      return 'أدخل البريد الإلكتروني أو الرقم الأكاديمي.';
    }
    if (input.runes.length < 5) {
      return 'يجب أن يتكون المعرف من 5 محارف على الأقل.';
    }
    if (_digits.hasMatch(input)) {
      return null;
    }
    if (input.contains('@')) {
      return email(input);
    }
    return 'أدخل بريدًا صحيحًا أو رقمًا أكاديميًا من أرقام فقط.';
  }

  static String? loginPassword(String? value) {
    final input = value ?? '';
    if (input.isEmpty) {
      return 'أدخل كلمة المرور.';
    }
    if (input.runes.length < 6) {
      return 'يجب ألا تقل كلمة المرور عن 6 محارف.';
    }
    return null;
  }

  static String? fullName(String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) {
      return 'أدخل الاسم الكامل.';
    }
    if (input.runes.length < 3) {
      return 'يجب ألا يقل الاسم عن 3 محارف.';
    }
    return null;
  }

  static String? academicId(String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) {
      return 'أدخل الرقم الأكاديمي.';
    }
    if (!_academicId.hasMatch(input)) {
      return 'يجب أن يتكون الرقم الأكاديمي من 9 إلى 10 أرقام فقط.';
    }
    return null;
  }

  static String? email(String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) {
      return 'أدخل البريد الإلكتروني.';
    }
    if (!_email.hasMatch(input)) {
      return 'أدخل بريدًا إلكترونيًا بصيغة صحيحة.';
    }
    final localPart = input.split('@').first;
    if (localPart.startsWith('.') ||
        localPart.endsWith('.') ||
        localPart.contains('..')) {
      return 'أدخل بريدًا إلكترونيًا بصيغة صحيحة.';
    }
    return null;
  }

  static String? strongPassword(String? value) {
    final input = value ?? '';
    if (input.isEmpty) {
      return 'أدخل كلمة المرور.';
    }
    if (input.runes.length < 8) {
      return 'يجب ألا تقل كلمة المرور عن 8 محارف.';
    }
    if (!_number.hasMatch(input)) {
      return 'أضف رقمًا واحدًا على الأقل إلى كلمة المرور.';
    }
    if (!_capitalLetter.hasMatch(input)) {
      return 'أضف حرفًا إنجليزيًا كبيرًا واحدًا على الأقل.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'أعد إدخال كلمة المرور.';
    }
    if (value != password) {
      return 'كلمتا المرور غير متطابقتين.';
    }
    return null;
  }

  static String? otp(String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) {
      return 'أدخل رمز التحقق.';
    }
    if (!_otp.hasMatch(input)) {
      return 'يجب أن يتكون رمز التحقق من 6 أرقام فقط.';
    }
    return null;
  }

  static String? acceptedTerms(bool? value) {
    if (value != true) {
      return 'يجب الموافقة على اللوائح والشروط الأكاديمية.';
    }
    return null;
  }
}
