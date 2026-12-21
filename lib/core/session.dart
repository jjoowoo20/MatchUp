/// 현재 로그인 토큰. ApiClient 가 요청마다 헤더에 넣는다.
/// (AuthService 와 ApiClient 가 서로를 import 하지 않도록 분리)
class Session {
  Session._();

  static String? token;

  /// 서버가 401(토큰 만료/무효)을 주면 호출됨 → AuthService 가 로그아웃 처리
  static void Function()? onUnauthorized;
}
