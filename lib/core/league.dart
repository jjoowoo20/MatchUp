import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'i18n.dart';

/// 지원하는 리그. 늘릴 때는 서버의 server/src/config.js 에도 추가.
enum League {
  premierLeague('PL', '프리미어리그', 'Premier League'),
  championsLeague('CL', '챔피언스리그', 'Champions League'),
  laLiga('PD', '라리가', 'La Liga'),
  bundesliga('BL1', '분데스리가', 'Bundesliga'),
  serieA('SA', '세리에 A', 'Serie A'),
  kLeague('KL1', 'K리그1', 'K League 1');

  const League(this.code, this._ko, this._en);

  /// 서버 API 에서 쓰는 리그 코드
  final String code;
  final String _ko;
  final String _en;

  String get label => tr(_ko, _en);

  /// 공식 로고 주소와, 글자를 뺀 심벌만 보이게 하는 확대 배율·위치·바탕색
  ({String url, double zoom, Alignment focus, Color bg}) get logo {
    String fd(String name) => 'https://crests.football-data.org/$name.png';
    const white = Color(0xFFFFFFFF);
    return switch (this) {
      premierLeague => (
        url: fd('PL'),
        zoom: 2.35,
        focus: const Alignment(-1.17, 0),
        bg: white,
      ),
      championsLeague => (
        url: fd('CL'),
        zoom: 1.75,
        focus: const Alignment(0, -1.1),
        bg: white,
      ),
      laLiga => (
        url: fd('PD'),
        zoom: 1.7,
        focus: const Alignment(-0.08, -1.14),
        bg: white,
      ),
      bundesliga => (
        url: fd('BL1'),
        zoom: 1.12,
        focus: const Alignment(0, -2),
        bg: const Color(0xFFD10214),
      ),
      serieA => (
        url: fd('SA'),
        zoom: 1.4,
        focus: const Alignment(0, -0.95),
        bg: white,
      ),
      kLeague => (
        url: 'https://www.kleague.com/assets/images/kemblem_60@3x.png',
        zoom: 0.62,
        focus: Alignment.center,
        bg: const Color(0xFF14284B),
      ),
    };
  }
}

/// 지금 보고 있는 리그. 바꾸면 홈/일정/순위/선수 탭이 그 리그로 다시 불러온다 (app.dart).
class LeagueState {
  LeagueState._();

  static final ValueNotifier<League> current = ValueNotifier(
    League.premierLeague,
  );
  static const _key = 'app_league';
  static const _storage = FlutterSecureStorage();

  /// 마지막으로 보던 리그 불러오기 (앱 시작 시)
  static Future<void> load() async {
    try {
      final code = await _storage.read(key: _key);
      for (final l in League.values) {
        if (l.code == code) current.value = l;
      }
    } catch (_) {
      // 저장소를 못 쓰는 환경(테스트 등)에서는 기본값(프리미어리그)
    }
  }

  static Future<void> set(League value) async {
    current.value = value;
    try {
      await _storage.write(key: _key, value: value.code);
    } catch (_) {}
  }
}
