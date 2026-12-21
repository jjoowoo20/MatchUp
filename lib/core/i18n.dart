import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 화면 언어: 한국어 / 영어
enum AppLang { ko, en }

/// 언어 설정. 바뀌면 앱 전체가 다시 그려진다 (app.dart).
class I18n {
  I18n._();

  static final ValueNotifier<AppLang> lang = ValueNotifier(AppLang.ko);
  static const _key = 'app_lang';
  static const _storage = FlutterSecureStorage();

  static bool get isEn => lang.value == AppLang.en;

  /// intl 날짜 포맷용 로케일 코드
  static String get localeCode => isEn ? 'en' : 'ko';

  /// 저장해 둔 언어 불러오기 (앱 시작 시)
  static Future<void> load() async {
    try {
      final v = await _storage.read(key: _key);
      if (v == 'en') lang.value = AppLang.en;
    } catch (_) {
      // 저장소를 못 쓰는 환경(테스트 등)에서는 기본값(한국어)
    }
  }

  static Future<void> set(AppLang value) async {
    lang.value = value;
    try {
      await _storage.write(key: _key, value: value.name);
    } catch (_) {}
  }

  static void toggle() => set(isEn ? AppLang.ko : AppLang.en);
}

/// 현재 언어에 맞는 문구. 사용: tr('다가오는 경기', 'Upcoming')
String tr(String ko, String en) => I18n.isEn ? en : ko;
