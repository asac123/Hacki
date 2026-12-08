import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

/// Built-in Chinese translation for Hacker News titles and comments.
///
/// Uses free endpoints that need no API key, with a fallback chain:
/// 1. Google Translate free endpoint (translate.googleapis.com)
/// 2. MyMemory (api.mymemory.translated.net)
///
/// Returns null when every provider fails, so callers keep showing the
/// original text instead of making anything up.
abstract final class TranslationService {
  static const String _targetLang = 'zh-CN';
  static const int _maxChunkLength = 1500;
  static const int _maxCacheEntries = 500;

  static final Map<String, String> _cache = <String, String>{};

  /// Translate [text] into Simplified Chinese.
  /// Returns the translated text, or null when translation is unavailable.
  /// Returns the original text unchanged when it is already mostly Chinese.
  static Future<String?> translate(String text) async {
    final String source = text.trim();
    if (source.isEmpty) {
      return null;
    }
    if (_cache.containsKey(source)) {
      return _cache[source];
    }
    if (_isMostlyChinese(source)) {
      return source;
    }

    final List<String> chunks = _splitIntoChunks(source);
    final List<String> translatedChunks = <String>[];
    for (final String chunk in chunks) {
      final String? translated = await _translateChunk(chunk);
      if (translated == null || translated.isEmpty) {
        return null;
      }
      translatedChunks.add(translated);
    }
    final String result = translatedChunks.join('\n');
    if (_cache.length >= _maxCacheEntries) {
      _cache.clear();
    }
    _cache[source] = result;
    return result;
  }

  /// Whether [text] is worth translating at all.
  static bool needsTranslation(String text) {
    final String source = text.trim();
    return source.isNotEmpty && !_isMostlyChinese(source);
  }

  /// Strip HTML tags and decode entities, returning plain text.
  static String plainTextFromHtml(String html) {
    final String text = html_parser.parse(html).body?.text ?? '';
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static bool _isMostlyChinese(String text) {
    final String compact = text.replaceAll(RegExp(r'\s'), '');
    if (compact.isEmpty) {
      return true;
    }
    final int cjk = RegExp(r'[\u4e00-\u9fff]').allMatches(compact).length;
    return cjk / compact.length > 0.5;
  }

  static List<String> _splitIntoChunks(String text) {
    if (text.length <= _maxChunkLength) {
      return <String>[text];
    }
    final List<String> chunks = <String>[];
    final List<String> paragraphs = text.split('\n');
    final StringBuffer current = StringBuffer();
    for (final String paragraph in paragraphs) {
      if (current.length + paragraph.length + 1 > _maxChunkLength) {
        if (current.isNotEmpty) {
          chunks.add(current.toString());
          current.clear();
        }
        if (paragraph.length > _maxChunkLength) {
          for (int i = 0; i < paragraph.length; i += _maxChunkLength) {
            final int end = (i + _maxChunkLength < paragraph.length)
                ? i + _maxChunkLength
                : paragraph.length;
            chunks.add(paragraph.substring(i, end));
          }
        } else {
          current.write(paragraph);
        }
      } else {
        if (current.isNotEmpty) {
          current.write('\n');
        }
        current.write(paragraph);
      }
    }
    if (current.isNotEmpty) {
      chunks.add(current.toString());
    }
    return chunks;
  }

  static Future<String?> _translateChunk(String chunk) async {
    final String? fromGoogle = await _translateWithGoogle(chunk);
    if (fromGoogle != null && fromGoogle.isNotEmpty) {
      return fromGoogle;
    }
    return _translateWithMyMemory(chunk);
  }

  static Future<String?> _translateWithGoogle(String text) async {
    try {
      final Uri uri = Uri.https(
        'translate.googleapis.com',
        '/translate_a/single',
        <String, String>{
          'client': 'gtx',
          'sl': 'auto',
          'tl': _targetLang,
          'dt': 't',
          'q': text,
        },
      );
      final http.Response response = await http
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        return null;
      }
      final dynamic data = jsonDecode(response.body);
      if (data is! List || data.isEmpty) {
        return null;
      }
      final dynamic sentences = data[0];
      if (sentences is! List) {
        return null;
      }
      final StringBuffer buffer = StringBuffer();
      for (final dynamic sentence in sentences) {
        if (sentence is List && sentence.isNotEmpty) {
          final dynamic piece = sentence[0];
          if (piece is String) {
            buffer.write(piece);
          }
        }
      }
      final String result = buffer.toString().trim();
      return result.isEmpty ? null : result;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _translateWithMyMemory(String text) async {
    try {
      final Uri uri = Uri.https(
        'api.mymemory.translated.net',
        '/get',
        <String, String>{'q': text, 'langpair': 'en|zh-CN'},
      );
      final http.Response response = await http
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        return null;
      }
      final dynamic data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) {
        return null;
      }
      final dynamic status = data['responseStatus'];
      final int? statusCode = status is int
          ? status
          : int.tryParse(status?.toString() ?? '');
      if (statusCode != 200) {
        return null;
      }
      final dynamic responseData = data['responseData'];
      if (responseData is! Map<String, dynamic>) {
        return null;
      }
      final dynamic translated = responseData['translatedText'];
      if (translated is! String) {
        return null;
      }
      final String result = translated.trim();
      if (result.isEmpty ||
          result.contains('QUERY LENGTH LIMIT') ||
          result.contains('INVALID')) {
        return null;
      }
      return result;
    } catch (_) {
      return null;
    }
  }
}
