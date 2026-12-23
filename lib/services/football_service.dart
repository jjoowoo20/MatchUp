import '../core/api_client.dart';
import '../core/formatters.dart';
import '../core/league.dart';
import '../models/match.dart';
import '../models/player.dart';
import '../models/player_detail.dart';
import '../models/standing.dart';
import '../models/team.dart';
import '../models/team_detail.dart';

/// 축구 데이터 조회. 실제 축구 API가 아니라 우리 Node 서버를 호출한다.
class FootballService {
  /// [league] 를 안 주면 지금 보고 있는 리그
  FootballService({ApiClient? client, String? league})
    : _api = client ?? ApiClient(),
      league = league ?? LeagueState.current.value.code;

  final ApiClient _api;
  final String league;

  Future<List<Standing>> getStandings() async {
    final data = await _api.get('/leagues/$league/standings') as List;
    return data
        .map((e) => Standing.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Match>> getMatches({
    required DateTime from,
    required DateTime to,
  }) async {
    final data =
        await _api.get(
              '/leagues/$league/matches',
              query: {'from': formatApiDate(from), 'to': formatApiDate(to)},
            )
            as List;
    return data.map((e) => Match.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<PlayerStat>> getScorers({int limit = 20}) async {
    final data =
        await _api.get('/leagues/$league/scorers', query: {'limit': '$limit'})
            as List;
    return data
        .map((e) => PlayerStat.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<TeamDetail> getTeam(int teamId) async => TeamDetail.fromJson(
    await _api.get('/teams/$teamId') as Map<String, dynamic>,
  );

  Future<List<Match>> getTeamRecentMatches(int teamId, {int limit = 5}) async {
    final data =
        await _api.get('/teams/$teamId/matches', query: {'limit': '$limit'})
            as List;
    return data.map((e) => Match.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// 검색용 전체 선수 명단 (모든 리그)
  Future<List<({Player player, Team team})>> getAllPlayers() async {
    final data = await _api.get('/players') as List;
    final seen = <int>{};
    return [
      for (final row in data.cast<Map<String, dynamic>>())
        if (Team.fromJson(row['team'] as Map<String, dynamic>) case final team)
          for (final p in (row['players'] as List).cast<Map<String, dynamic>>())
            if (seen.add(p['id'] as int))
              (player: Player.fromJson(p), team: team),
    ];
  }

  /// [fast]: 바로 되는 정보만 먼저 받는다. 빠진 것이 있으면 [PlayerDetail.partial]
  Future<PlayerDetail> getPlayer(int playerId, {bool fast = false}) async =>
      PlayerDetail.fromJson(
        await _api.get(
              '/players/$playerId',
              query: {'league': league, if (fast) 'fast': '1'},
            )
            as Map<String, dynamic>,
      );
}
