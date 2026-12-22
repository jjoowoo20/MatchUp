import '../core/countries_ko.dart';
import '../core/i18n.dart';
import '../core/names_ko.dart';
import 'team.dart';

/// 경력 한 줄 (클럽 또는 대표팀)
class CareerSpell {
  const CareerSpell({
    required this.team,
    this.teamId,
    this.from,
    this.to,
    this.ended = false,
    this.appearances,
    this.goals,
    this.loan = false,
    this.youth = false,
    this.current = false,
  });

  final Team team; // 우리 구단이면 엠블럼까지, 아니면 이름만
  final int? teamId; // 앱에 구단 화면이 있는 경우만
  final String? from; // "2018" 또는 "2018-07"
  final String? to;
  final bool ended; // 떠난 건 확실한데 날짜를 모를 수 있음
  final int? appearances;
  final int? goals;
  final bool loan;
  final bool youth; // 유스팀
  final bool current;

  factory CareerSpell.fromJson(Map<String, dynamic> json) {
    final teamId = json['teamId'] as int?;
    final name = _clubName(json['name'] as Map<String, dynamic>);
    return CareerSpell(
      team: Team(
        id: teamId ?? name.hashCode,
        name: name,
        shortName: name,
        crest:
            json['crest'] as String? ??
            (teamId == null
                ? null
                : 'https://crests.football-data.org/$teamId.png'),
      ),
      teamId: teamId,
      from: json['from'] as String?,
      to: json['to'] as String?,
      ended: json['ended'] == true,
      appearances: json['appearances'] as int?,
      goals: json['goals'] as int?,
      loan: json['loan'] == true,
      youth: json['youth'] == true,
      current: json['current'] == true,
    );
  }

  /// "2017.07 ~ 2018.06", "2024 ~ 현재", 모르는 쪽은 비워 둔다
  String get period {
    String d(String? v) => v?.replaceAll('-', '.') ?? '';
    if (current) {
      final now = tr('현재', 'Present');
      return from == null ? now : '${d(from)} ~ $now';
    }
    if (from == null && to == null) return tr('기간 정보 없음', 'Dates unknown');
    if (from != null && from == to) return d(from);
    return '${d(from)} ~ ${d(to)}'.trim();
  }
}

final _national = RegExp(
  r"^(.+?) (?:men's )?(?:national|Olympic)(?: under-(\d+))?.*team$",
);

/// 구단·대표팀 이름. 한국어 표기가 없으면 "벨기에 U-21 국가대표팀", "포르투 B" 처럼 만든다
String _clubName(Map<String, dynamic> name) {
  final en = name['en'] as String;
  final nation =
      _national.firstMatch(en) ?? RegExp(r'^(.+) U-?(\d+)$').firstMatch(en);
  if (nation != null) {
    final country = nation[1]!;
    final under = nation[2] == null ? '' : ' U-${nation[2]}';
    final olympic = en.contains('Olympic');
    if (I18n.isEn) return '$country${olympic ? ' Olympic' : under}';
    final ko = displayCountry(country);
    if (ko != country) return '$ko$under ${olympic ? '올림픽' : '국가'}대표팀';
  }
  if (I18n.isEn) return en;
  final ko = (name['ko'] as String?)
      ?.replaceFirst(' 축구 국가대표팀', ' 국가대표팀')
      .replaceFirst(RegExp(r' (FC|CF)$'), '');
  final known = koTeam(en) ?? ko;
  if (known != null) return known;
  final reserve = RegExp(r'^(.+) (B|II|C)$').firstMatch(en);
  final parent = reserve == null ? null : koTeam(reserve[1]!);
  return parent == null ? en : '$parent ${reserve![2]}';
}

/// 대회별 이번 시즌 기록 (득점 랭킹 50위 안에 있을 때만)
class CompetitionStat {
  const CompetitionStat({
    required this.league,
    required this.appearances,
    required this.goals,
    required this.assists,
    this.goalRank,
  });

  final String league;
  final int appearances;
  final int goals;
  final int assists;
  final int? goalRank;

  factory CompetitionStat.fromJson(Map<String, dynamic> json) =>
      CompetitionStat(
        league: json['league'] as String,
        appearances: (json['appearances'] ?? 0) as int,
        goals: (json['goals'] ?? 0) as int,
        assists: (json['assists'] ?? 0) as int,
        goalRank: json['goalRank'] as int?,
      );
}

class Award {
  const Award({required this.name, this.year});

  final String name;
  final String? year;

  factory Award.fromJson(Map<String, dynamic> json) {
    final name = json['name'] as Map<String, dynamic>;
    final en = name['en'] as String;
    return Award(
      name: tr((name['ko'] ?? _awards[en] ?? en) as String, en),
      year: json['year'] as String?,
    );
  }
}

/// 위키데이터에 한국어 이름이 없는 상
const _awards = <String, String>{
  'Best Young Player Award': '영플레이어상',
  "IFFHS World's Best Goalkeeper": 'IFFHS 올해의 골키퍼',
  'La Liga Player of the Month': '라리가 이달의 선수',
  'The Best FIFA Goalkeeper': 'FIFA 올해의 골키퍼',
  'FWA Footballer of the Year': 'FWA 올해의 선수',
  'The Guardian Footballer of the Year': '가디언 올해의 축구 선수',
  'Premier League Golden Glove': '프리미어리그 골든 글러브',
  'Golden Glove Award': '골든 글러브',
  'World Cup Golden Boot': '월드컵 골든 부트',
  'Fritz Walter Medal': '프리츠 발터 메달',
  'Guldbollen': '스웨덴 올해의 선수',
  'Gullballen': '노르웨이 올해의 선수',
  'Norwegian Sportsperson of the Year': '노르웨이 올해의 스포츠인',
  'BBC Sports Personality of the Year Award': 'BBC 올해의 스포츠인',
  'Knight of the Legion of Honour': '프랑스 레지옹 도뇌르 훈장',
  'Knight of the National Order of Merit': '프랑스 국가 공로 훈장',
  'Knight of the Order of Merit of the Italian Republic': '이탈리아 공화국 공로 훈장',
  'Member of the Order of the British Empire': '대영제국 훈장(MBE)',
};
