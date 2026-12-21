import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  /// 우리 Node 서버 주소.
  /// 실행 시 바꾸려면: flutter run --dart-define=API_BASE_URL=http://192.168.0.10:3000/api
  static String get apiBaseUrl {
    const fromEnv = String.fromEnvironment('API_BASE_URL');
    if (fromEnv.isNotEmpty) return fromEnv;
    // 안드로이드 에뮬레이터에서는 PC의 localhost 가 10.0.2.2
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/api';
    }
    return 'http://localhost:3000/api';
  }

  /// 기본 리그. 나중에 리그 선택 기능이 생기면 상태로 옮기면 됨.
  static const String defaultLeague = 'PL';
}
