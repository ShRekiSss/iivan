import 'dart:io';

import 'package:flutter/services.dart';

/// Управляет Android ForegroundService для длинных загрузок GGUF.
/// Без него Android 12+ / Doze может убить процесс при свёрнутом приложении.
class DownloadForegroundService {
  static const MethodChannel _channel =
      MethodChannel('com.iivan.app/download_service');

  static int _activeDownloads = 0;

  /// Переопределение только в тестах (на хосте Platform.isAndroid == false).
  static bool? forceAndroidForTests;

  static bool get _isAndroid => forceAndroidForTests ?? Platform.isAndroid;

  static Future<void> start(String title) async {
    if (!_isAndroid) return;
    _activeDownloads++;
    try {
      await _channel.invokeMethod<void>('start', {'title': title});
    } catch (_) {
      _activeDownloads = _activeDownloads > 0 ? _activeDownloads - 1 : 0;
    }
  }

  static Future<void> stop() async {
    if (!_isAndroid || _activeDownloads == 0) return;
    _activeDownloads--;
    if (_activeDownloads > 0) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (_) {
      // Сервис мог быть остановлен системой.
    }
  }

  /// Сбрасывает состояние (используется в тестах).
  static void resetForTests() {
    _activeDownloads = 0;
    forceAndroidForTests = null;
  }
}
