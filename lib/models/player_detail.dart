import 'career.dart';
import 'hero_photo.dart';
import 'match.dart';
import 'team.dart';
import '../core/i18n.dart';
import '../core/names_ko.dart';

class PlayerDetail {
  const PlayerDetail({
    required this.id,
    required this.name,
    required this.recentMatches,
    this.position,
    this.nationality,
    this.flag,
    this.dateOfBirth,
    this.shirtNumber,
    this.team,
    this.stats,
    this.profile,
    this.contractUntil,
    this.photo,
    this.competitions = const [],
    this.career = const [],
    this.national = const [],
    this.awards = const [],
    this.upcomingMatches = const [],
    this.partial = false,
  });

  final int id;
  final String name;
  final String? position;
  final String? nationality;
  final String? flag; // 국기 이미지 주소
  final DateTime? dateOfBirth;
  final int? shirtNumber;
  final Team? team;
  final PlayerSeasonStats? stats; // 기록을 못 구하면 null
  final PlayerProfile? profile; // 위키데이터/TheSportsDB 보강 정보, 없으면 null
  final HeroPhoto? photo; // 세리머니 장면 (없는 선수가 많다)
  final String? contractUntil; // "2029-06"
  final List<CompetitionStat> competitions; // 대회별 이번 시즌 기록
  final List<CareerSpell> career; // 클럽 경력 (오래된 순)
  final List<CareerSpell> national; // 대표팀 경력
  final List<Award> awards;
  final List<Match> upcomingMatches;
  final List<Match> recentMatches;

  /// 늦는 정보가 빠진 채로 먼저 온 것 (곧 다시 받는다)
  final bool partial;

  /// 화면에 보일 이름 (한국어 모드면 한글)
  String get displayName => displayPlayerName(name);

  int? get age {
    final dob = dateOfBirth;
    if (dob == null) return null;
    final now = DateTime.now();
    final hadBirthday =
        now.month > dob.month || (now.month == dob.month && now.day >= dob.day);
    return now.year - dob.year - (hadBirthday ? 0 : 1);
  }

  factory PlayerDetail.fromJson(Map<String, dynamic> json) => PlayerDetail(
    id: json['id'] as int,
    name: json['name'] as String,
    position: json['position'] as String?,
    nationality: json['nationality'] as String?,
    flag: json['flag'] as String?,
    dateOfBirth: json['dateOfBirth'] == null
        ? null
        : DateTime.tryParse(json['dateOfBirth'] as String),
    shirtNumber: json['shirtNumber'] as int?,
    team: json['team'] == null
        ? null
        : Team.fromJson(json['team'] as Map<String, dynamic>),
    stats: json['stats'] == null
        ? null
        : PlayerSeasonStats.fromJson(json['stats'] as Map<String, dynamic>),
    profile: json['profile'] == null
        ? null
        : PlayerProfile.fromJson(json['profile'] as Map<String, dynamic>),
    recentMatches: _list(json['recentMatches'], Match.fromJson),
    photo: json['moment'] == null
        ? null
        : HeroPhoto.fromJson(json['moment'] as Map<String, dynamic>),
    contractUntil: json['contractUntil'] as String?,
    competitions: _list(json['competitions'], CompetitionStat.fromJson),
    career: _list(json['career'], CareerSpell.fromJson),
    national: _list(json['national'], CareerSpell.fromJson),
    awards: _list(json['awards'], Award.fromJson),
    upcomingMatches: _list(json['upcomingMatches'], Match.fromJson),
    partial: json['partial'] == true,
  );

  static List<T> _list<T>(
    Object? json,
    T Function(Map<String, dynamic>) convert,
  ) => [
    for (final e in json as List? ?? []) convert(e as Map<String, dynamic>),
  ];
}

/// 이번 시즌 기록 (API 플랜에 따라 일부 항목은 null)
class PlayerSeasonStats {
  const PlayerSeasonStats({
    required this.appearances,
    required this.goals,
    required this.assists,
    this.league,
    this.minutesPlayed,
    this.yellowCards,
    this.redCards,
  });

  final int appearances;
  final int goals;
  final int assists;
  final String? league; // 어느 리그 기록인지
  final int? minutesPlayed;
  final int? yellowCards;
  final int? redCards;

  factory PlayerSeasonStats.fromJson(Map<String, dynamic> json) =>
      PlayerSeasonStats(
        appearances: (json['appearances'] ?? 0) as int,
        goals: (json['goals'] ?? 0) as int,
        assists: (json['assists'] ?? 0) as int,
        league: json['league'] as String?,
        minutesPlayed: json['minutesPlayed'] as int?,
        yellowCards: json['yellowCards'] as int?,
        redCards: json['redCards'] as int?,
      );
}

class PlayerProfile {
  const PlayerProfile({
    this.photo,
    this.height,
    this.weight,
    this.birthPlace,
    this.description,
    this.foot,
    this.signing,
    this.source,
  });

  final String? photo;
  final String? height;
  final String? weight;
  final String? birthPlace;
  final String? description;
  final String? foot; // Left | Right | Both
  final String? signing; // 이적료
  final String? source;

  factory PlayerProfile.fromJson(Map<String, dynamic> json) => PlayerProfile(
    photo: json['photo'] as String?,
    height: json['height'] as String?,
    weight: json['weight'] as String?,
    birthPlace: _pick(json, 'birthPlace'),
    description: _pick(json, 'description'),
    foot: json['foot'] as String?,
    signing: json['signing'] as String?,
    source: json['source'] as String?,
  );

  /// 한국어 모드면 한글 값(…Ko)을 먼저
  static String? _pick(Map<String, dynamic> json, String key) {
    final en = json[key] as String?;
    return I18n.isEn ? en : (json['${key}Ko'] as String?) ?? en;
  }
}
