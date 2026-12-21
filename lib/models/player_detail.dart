import 'match.dart';
import 'team.dart';
import '../core/names_ko.dart';

class PlayerDetail {
  const PlayerDetail({
    required this.id,
    required this.name,
    required this.recentMatches,
    this.position,
    this.nationality,
    this.dateOfBirth,
    this.shirtNumber,
    this.team,
    this.stats,
    this.profile,
  });

  final int id;
  final String name;
  final String? position;
  final String? nationality;
  final DateTime? dateOfBirth;
  final int? shirtNumber;
  final Team? team;
  final PlayerSeasonStats? stats; // 기록을 못 구하면 null
  final PlayerProfile? profile; // TheSportsDB 보강 정보, 없으면 null
  final List<Match> recentMatches;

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
    recentMatches: (json['recentMatches'] as List? ?? [])
        .map((m) => Match.fromJson(m as Map<String, dynamic>))
        .toList(),
  );
}

/// 이번 시즌 기록 (API 플랜에 따라 일부 항목은 null)
class PlayerSeasonStats {
  const PlayerSeasonStats({
    required this.appearances,
    required this.goals,
    required this.assists,
    this.minutesPlayed,
    this.yellowCards,
    this.redCards,
  });

  final int appearances;
  final int goals;
  final int assists;
  final int? minutesPlayed;
  final int? yellowCards;
  final int? redCards;

  factory PlayerSeasonStats.fromJson(Map<String, dynamic> json) =>
      PlayerSeasonStats(
        appearances: (json['appearances'] ?? 0) as int,
        goals: (json['goals'] ?? 0) as int,
        assists: (json['assists'] ?? 0) as int,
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
    this.source,
  });

  final String? photo;
  final String? height;
  final String? weight;
  final String? birthPlace;
  final String? description;
  final String? source;

  factory PlayerProfile.fromJson(Map<String, dynamic> json) => PlayerProfile(
    photo: json['photo'] as String?,
    height: json['height'] as String?,
    weight: json['weight'] as String?,
    birthPlace: json['birthPlace'] as String?,
    description: json['description'] as String?,
    source: json['source'] as String?,
  );
}
