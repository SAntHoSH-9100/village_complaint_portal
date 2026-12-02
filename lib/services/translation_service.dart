import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Exception thrown when translation fails due to network, rate limit, or HTTP errors.
class TranslationException implements Exception {
  final String message;
  TranslationException(this.message);

  @override
  String toString() => message;
}

/// Service to translate non-English grievance text into English for AI analysis.
///
/// NOTE: Public endpoints used in this prototype are experimental.
/// Production deployments should route translation requests through a secure
/// backend service rather than hardcoding API secrets or relying on unauthenticated public endpoints.
class TranslationService {
  /// Maps app language names or locale codes to ISO-639-1 language codes.
  static String mapLanguageToCode(String lang) {
    final lower = lang.toLowerCase();
    if (lower.contains('te') || lower.contains('telugu')) return 'te';
    if (lower.contains('hi') || lower.contains('hindi')) return 'hi';
    if (lower.contains('ta') || lower.contains('tamil')) return 'ta';
    if (lower.contains('kn') || lower.contains('kannada')) return 'kn';
    if (lower.contains('ml') || lower.contains('malayalam')) return 'ml';
    return 'en';
  }

  /// Translates [text] from [sourceLanguage] to English.
  /// Skips network call if [sourceLanguage] is already English or text is empty.
  static Future<String> translateToEnglish({
    required String text,
    required String sourceLanguage,
  }) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) {
      return '';
    }

    final sourceCode = mapLanguageToCode(sourceLanguage);

    // Skip network request for English text
    if (sourceCode == 'en') {
      return trimmedText;
    }

    // Try Google Translate GTX public endpoint
    try {
      final uri = Uri.parse(
        'https://translate.googleapis.com/translate_a/single?client=gtx&sl=$sourceCode&tl=en&dt=t&q=${Uri.encodeComponent(trimmedText)}',
      );

      final response = await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> decoded =
            jsonDecode(response.body) as List<dynamic>;
        if (decoded.isNotEmpty && decoded[0] is List) {
          final StringBuffer sb = StringBuffer();
          for (final item in decoded[0]) {
            if (item is List && item.isNotEmpty && item[0] is String) {
              sb.write(item[0]);
            }
          }
          final translated = sb.toString().trim();
          if (translated.isNotEmpty) {
            return translated;
          }
        }
      }
    } catch (_) {
      // Fall through to secondary attempt or throw error
    }

    // Secondary attempt: MyMemory Public Translation API
    try {
      final uri = Uri.parse(
        'https://api.mymemory.translated.net/get?q=${Uri.encodeComponent(trimmedText)}&langpair=$sourceCode|en',
      );

      final response = await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data =
            jsonDecode(response.body) as Map<String, dynamic>;
        final responseData = data['responseData'];
        if (responseData != null && responseData['translatedText'] != null) {
          final translated = (responseData['translatedText'] as String).trim();
          if (translated.isNotEmpty &&
              !translated.contains('MYMEMORY WARNING')) {
            return translated;
          }
        }
      }
    } catch (_) {
      // Fall through to exception
    }

    throw TranslationException(
      'Translation unavailable. Please check network connection or try again.',
    );
  }
}
