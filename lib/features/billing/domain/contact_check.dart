/// Checks the phone number or email typed for a bill.
class ContactCheck {
  const ContactCheck._();

  static final _email = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9](?:[A-Za-z0-9\-]*[A-Za-z0-9])?'
    r'(?:\.[A-Za-z0-9](?:[A-Za-z0-9\-]*[A-Za-z0-9])?)*\.[A-Za-z]{2,}$',
  );

  /// An Indian mobile number (optionally with +91, 91 or 0), or a landline
  /// with its STD code.
  static final _phone = RegExp(r'^(?:(?:\+?91|0)?[6-9]\d{9}|0\d{9,11})$');

  static bool isEmail(String raw) => _email.hasMatch(raw.trim());

  static bool isPhone(String raw) =>
      _phone.hasMatch(raw.replaceAll(RegExp(r'[\s\-()]'), ''));

  /// Null when [raw] is a valid phone number or email, otherwise what to fix.
  static String? problem(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return 'Enter a phone number or email.';
    if (isEmail(text) || isPhone(text)) return null;
    return text.contains('@')
        ? 'Enter an email like name@example.com.'
        : 'Enter a 10-digit phone number or an email.';
  }
}
