// [FILE BARU: lib/core/utils/logger.dart]
import 'package:flutter/foundation.dart';
import 'dart:developer' as developer;

class Log {
  static void i(String tag, String message) {
    if (kDebugMode) developer.log('ℹ️ [INFO] $message', name: tag);
  }

  static void d(String tag, String message) {
    if (kDebugMode) developer.log('🐛 [DEBUG] $message', name: tag);
  }

  static void s(String tag, String message) {
    if (kDebugMode) developer.log('✅ [SUCCESS] $message', name: tag);
  }

  static void w(String tag, String message) {
    if (kDebugMode) developer.log('⚠️ [WARNING] $message', name: tag);
  }

  static void e(String tag, String message, {dynamic error, StackTrace? stackTrace}) {
    if (kDebugMode) {
      developer.log(
        '🛑 [ERROR] $message',
        name: tag,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  static void net(String method, String url, {int? status, String? body}) {
    if (kDebugMode) {
      final statusIcon = (status != null && status >= 200 && status < 300) ? '🟢' : '🔴';
      developer.log(
        '$statusIcon [$method] $status $url \n📦 Body: $body',
        name: 'HTTP',
      );
    }
  }
}