import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 라이트 / 다크 모드. 바뀌면 앱 전체가 새 색으로 다시 그려진다 (app.dart).
class AppMode {
  AppMode._();

  static final ValueNotifier<Brightness> current = ValueNotifier(
    Brightness.dark,
  );
  static const _key = 'app_mode';
  static const _storage = FlutterSecureStorage();

  static bool get isDark => current.value == Brightness.dark;

  /// 저장해 둔 모드 불러오기 (앱 시작 시)
  static Future<void> load() async {
    try {
      final v = await _storage.read(key: _key);
      if (v == 'light') current.value = Brightness.light;
    } catch (_) {
      // 저장소를 못 쓰는 환경(테스트 등)에서는 기본값(다크)
    }
  }

  static Future<void> toggle() async {
    current.value = isDark ? Brightness.light : Brightness.dark;
    try {
      await _storage.write(key: _key, value: current.value.name);
    } catch (_) {}
  }
}
