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
    // 서버가 웹 앱까지 함께 열어 준 경우(공유 링크) 같은 주소를 쓴다.
    // 이 컴퓨터에서 앱만 따로 띄운 경우(localhost 의 다른 포트)는 3000번 서버
    if (kIsWeb && Uri.base.host != 'localhost') {
      return '${Uri.base.origin}/api';
    }
    return 'http://localhost:3000/api';
  }

  /// 외부 이미지(엠블럼, 선수 사진)를 우리 서버를 거쳐 받는 주소.
  /// 웹에서 이미지 서버의 CORS 정책 때문에 깨지는 것을 막는다.
  /// [width] 를 주면 그 크기로 줄인 사진 (서버는 160, 512 만 만든다)
  static String imageUrl(String url, {int? width}) =>
      '$apiBaseUrl/img?url=${Uri.encodeQueryComponent(url)}'
      '${width == null ? '' : '&w=$width'}';

  /// 구단 감독 사진. 없으면 서버가 404.
  static String coachPhotoUrl(int teamId, String coach) =>
      '$apiBaseUrl/photos/coach/$teamId?n=${Uri.encodeQueryComponent(coach)}';

  /// 이름(+생년월일)으로 선수 얼굴 사진을 찾아주는 서버 주소. 없으면 서버가 404.
  static String playerPhotoUrl(
    String name, {
    String? dateOfBirth,
    int width = 512,
  }) {
    final q = {
      'v': '6', // 사진 찾는 방법이 바뀌면 올린다 (브라우저가 기억한 "사진 없음" 무시)
      'name': name,
      if (dateOfBirth != null && dateOfBirth.length >= 10)
        'dob': dateOfBirth.substring(0, 10),
      'w': '$width',
    };
    return Uri.parse(
      '$apiBaseUrl/photos/player',
    ).replace(queryParameters: q).toString();
  }
}
