class AppLanguages {
  static const List<Map<String, String>> languages = [
    {'name': 'English', 'code': 'en_IN'},
    {'name': 'Telugu', 'code': 'te_IN'},
    {'name': 'Hindi', 'code': 'hi_IN'},
    {'name': 'Tamil', 'code': 'ta_IN'},
    {'name': 'Kannada', 'code': 'kn_IN'},
    {'name': 'Malayalam', 'code': 'ml_IN'},
  ];

  static String getLanguageName(String code) {
    final lang = languages.firstWhere(
      (item) => item['code'] == code,
      orElse: () => {'name': 'English', 'code': 'en_IN'},
    );
    return lang['name']!;
  }
}
