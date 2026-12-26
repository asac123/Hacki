import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

/// Built-in Chinese translation for Hacker News story titles.
///
/// Comment translation is provided by upstream Hacki's native
/// on-device translation; this service only covers story titles,
/// which upstream does not translate.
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

  /// MyMemory's anonymous endpoint rejects queries longer than about
  /// 500 bytes, so the fallback path uses much smaller chunks.
  static const int _maxMyMemoryChunkLength = 400;
  static const int _maxCacheEntries = 500;

  /// How many of the oldest cached entries to drop when the cache is
  /// full, instead of clearing everything at once.
  static const int _cacheEvictBatch = 50;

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
      // Mark as recently used by re-inserting at the end, so the LRU
      // eviction below drops entries that really have not been used.
      final String cached = _cache.remove(source)!;
      _cache[source] = cached;
      return cached;
    }
    if (_isMostlyChinese(source)) {
      return source;
    }

    final List<String> chunks = _splitIntoChunks(source);
    final List<String> translatedChunks = <String>[];
    bool anyTranslated = false;
    bool allTranslated = true;
    for (final String chunk in chunks) {
      final String? translated = await _translateChunk(chunk);
      if (translated == null || translated.isEmpty) {
        // One chunk failing no longer drops the whole translation.
        // Keep the original text for that chunk so the result still
        // covers the full content, and keep the chunks that did
        // translate.
        allTranslated = false;
        translatedChunks.add(chunk);
        continue;
      }
      anyTranslated = true;
      translatedChunks.add(translated);
    }
    if (!anyTranslated) {
      return null;
    }
    final String result = translatedChunks.join('\n');
    // Only cache fully translated results, so a later retry can still
    // attempt the chunks that failed this time.
    if (allTranslated) {
      _evictOldestIfNeeded();
      _cache[source] = result;
    }
    return result;
  }

  /// Drop the oldest cached entries when the cache is full, instead of
  /// clearing everything at once. The cache map keeps insertion order,
  /// so the first keys are the least recently used ones (see the
  /// re-insert on cache hit in [translate]).
  static void _evictOldestIfNeeded() {
    if (_cache.length < _maxCacheEntries) {
      return;
    }
    final List<String> oldestKeys = _cache.keys
        .take(_cacheEvictBatch)
        .toList();
    for (final String key in oldestKeys) {
      _cache.remove(key);
    }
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
      final Object? decoded = jsonDecode(response.body);
      if (decoded is! List<Object?> || decoded.isEmpty) {
        return null;
      }
      final Object? sentences = decoded.first;
      if (sentences is! List<Object?>) {
        return null;
      }
      final StringBuffer buffer = StringBuffer();
      for (final Object? sentence in sentences) {
        if (sentence is List<Object?> && sentence.isNotEmpty) {
          final Object? piece = sentence.first;
          if (piece is String) {
            buffer.write(piece);
          }
        }
      }
      final String result = buffer.toString().trim();
      return result.isEmpty ? null : result;
    } on Exception catch (_) {
      return null;
    }
  }

  static Future<String?> _translateWithMyMemory(String text) async {
    if (text.length > _maxMyMemoryChunkLength) {
      // The anonymous MyMemory endpoint rejects long queries, so split
      // the text into smaller pieces and translate them one by one.
      final List<String> parts = _splitForMyMemory(text);
      final List<String> translatedParts = <String>[];
      for (final String part in parts) {
        final String? translated = await _translateWithMyMemory(part);
        if (translated == null || translated.isEmpty) {
          return null;
        }
        translatedParts.add(translated);
      }
      return translatedParts.join(' ');
    }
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
      final Object? decoded = jsonDecode(response.body);
      if (decoded is! Map<String, Object?>) {
        return null;
      }
      final Object? status = decoded['responseStatus'];
      final int? statusCode = status is int
          ? status
          : int.tryParse(status?.toString() ?? '');
      if (statusCode != 200) {
        return null;
      }
      final Object? responseData = decoded['responseData'];
      if (responseData is! Map<String, Object?>) {
        return null;
      }
      final Object? translated = responseData['translatedText'];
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
    } on Exception catch (_) {
      return null;
    }
  }

  /// Split [text] into pieces of at most [_maxMyMemoryChunkLength]
  /// characters, preferring to break at a sentence end or a line break
  /// so the fallback translations stay readable.
  static List<String> _splitForMyMemory(String text) {
    final List<String> parts = <String>[];
    int start = 0;
    while (start < text.length) {
      final int end = start + _maxMyMemoryChunkLength;
      if (end >= text.length) {
        parts.add(text.substring(start));
        break;
      }
      int breakAt = -1;
      for (int i = end - 1; i > start; i--) {
        final String ch = text[i];
        if (ch == '\n' || ch == '.' || ch == '!' || ch == '?') {
          breakAt = i + 1;
          break;
        }
      }
      if (breakAt <= start) {
        breakAt = end;
      }
      parts.add(text.substring(start, breakAt));
      start = breakAt;
    }
    return parts;
  }
}
