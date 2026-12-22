import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'i18n.dart';

/// 지원하는 리그. 늘릴 때는 서버의 server/src/config.js 에도 추가.
enum League {
  premierLeague('PL', '프리미어리그', 'Premier League'),
  championsLeague('CL', '챔피언스리그', 'Champions League'),
  laLiga('PD', '라리가', 'La Liga'),
  bundesliga('BL1', '분데스리가', 'Bundesliga'),
  serieA('SA', '세리에 A', 'Serie A');

  const League(this.code, this._ko, this._en);

  /// 서버 API 에서 쓰는 리그 코드
  final String code;
  final String _ko;
  final String _en;

  String get label => tr(_ko, _en);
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
