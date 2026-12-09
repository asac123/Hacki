import 'dart:io';

import 'package:hacki/extensions/date_time_extension.dart';
import 'package:intl/intl.dart';

enum DateDisplayFormat {
  timeAgo,
  yMd,
  yMEd,
  yMMMd,
  yMMMEd;

  String get description {
    final DateTime exampleDate = DateTime.now().subtract(
      const Duration(days: 5),
    );
    return switch (this) {
      timeAgo => exampleDate.toTimeAgoString(),
      yMd || yMEd || yMMMd || yMMMEd => () {
        final String defaultLocale = Platform.localeName;
        final DateFormat formatter = DateFormat(name, defaultLocale).add_Hm();
        return formatter.format(exampleDate);
      }(),
    };
  }

  String convertToString(int timestamp) {
    final bool isTimeAgo = this == timeAgo;

    if (!isTimeAgo) {
      final String? cached = _cache[timestamp];
      if (cached != null) {
        return cached;
      }
    }

    int updatedTimeStamp = timestamp;
    if (updatedTimeStamp < 9999999999) {
      updatedTimeStamp = updatedTimeStamp * 1000;
    }

    final DateTime date = DateTime.fromMillisecondsSinceEpoch(updatedTimeStamp);

    if (isTimeAgo) {
      return date.toTimeAgoString();
    } else {
      final String defaultLocale = Platform.localeName;
      final DateFormat formatter = DateFormat(name, defaultLocale).add_Hm();
      final String dateString = formatter.format(date);
      if (_cache.length >= _maxCacheEntries) {
        _cache.remove(_cache.keys.first);
      }
      _cache[timestamp] = dateString;
      return dateString;
    }
  }

  static void clearCache() => _cache.clear();

  /// Cap the formatted-date cache so a long session does not grow it
  /// without bound; the oldest entry is dropped when it is full.
  static const int _maxCacheEntries = 500;

  static Map<int, String> _cache = <int, String>{};
}
