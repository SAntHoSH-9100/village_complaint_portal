/// Checks whether [text] contains potential PII such as email addresses or phone numbers.
bool containsPii(String text) {
  if (text.trim().isEmpty) return false;

  // 1. Email address check
  final emailRegExp = RegExp(r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}');
  if (emailRegExp.hasMatch(text)) {
    return true;
  }

  // 2. Phone number / long digit sequence check
  // Strip spaces, dashes, dots, plus signs, and parentheses
  final cleanedText = text.replaceAll(RegExp(r'[\s\-\.\+\(\)]'), '');

  // Check for 7 or more consecutive digits in the cleaned string
  final digitRegExp = RegExp(r'\d{7,}');
  if (digitRegExp.hasMatch(cleanedText)) {
    return true;
  }

  return false;
}
