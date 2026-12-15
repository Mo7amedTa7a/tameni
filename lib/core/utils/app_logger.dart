import 'dart:collection';
import 'package:flutter/foundation.dart';

/// Severity levels for structured local fallback logs.
enum AppLogLevel { info, warning, error }

/// A single diagnostic log record stored locally without PII.
class AppLogEntry {
  const AppLogEntry({
    required this.timestamp,
    required this.level,
    required this.tag,
    required this.message,
  });

  final DateTime timestamp;
  final AppLogLevel level;
  final String tag;
  final String message;

  @override
  String toString() =>
      '[${timestamp.toIso8601String()}][${level.name.toUpperCase()}][$tag] $message';
}

/// Lightweight local fallback logger with a bounded in-memory ring buffer.
abstract final class AppLogger {
  static const int _maxEntries = 100;
  static final ListQueue<AppLogEntry> _entries = ListQueue<AppLogEntry>();

  static List<AppLogEntry> get recentEntries =>
      List<AppLogEntry>.unmodifiable(_entries);

  static void info(String tag, String message) {
    _record(AppLogLevel.info, tag, message);
  }

  static void warning(String tag, String message) {
    _record(AppLogLevel.warning, tag, message);
  }

  static void error(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final details = error == null ? message : '$message ($error)';
    _record(AppLogLevel.error, tag, details);
    if (kDebugMode && stackTrace != null) {
      debugPrintStack(stackTrace: stackTrace, label: '[$tag]');
    }
  }

  static void clear() {
    _entries.clear();
  }

  static void _record(AppLogLevel level, String tag, String message) {
    final entry = AppLogEntry(
      timestamp: DateTime.now().toUtc(),
      level: level,
      tag: tag,
      message: message,
    );
    if (_entries.length >= _maxEntries) {
      _entries.removeFirst();
    }
    _entries.addLast(entry);
    if (kDebugMode) {
      debugPrint(entry.toString());
    }
  }
}
