import '../core/i18n.dart';
import 'hero_photo.dart';
import 'lineup.dart';
import 'player.dart';
import 'team.dart';

/// 가장 최근 경기의 선수 평점
class MatchRatings {
  const MatchRatings({
    required this.date,
    required this.official,
    required this.players,
    this.basic = false,
    this.older = const {},
  });

  final DateTime date;
  final bool official; // false = 공식 기록으로 계산한 점수
  final bool basic; // 골·도움·카드 같은 기본 기록만으로 계산한 점수
  final Map<int, double> players; // 선수 번호 → 평점
  final Set<int> older; // 이 경기에 안 뛰어서 마지막으로 뛴 경기의 평점을 쓴 선수

  factory MatchRatings.fromJson(Map<String, dynamic> json) => MatchRatings(
    date: DateTime.parse(json['date'] as String),
    official: json['official'] == true,
    basic: json['basic'] == true,
    players: {
      for (final e in (json['players'] as Map<String, dynamic>).entries)
        int.parse(e.key): (e.value as num).toDouble(),
    },
    older: {
      for (final id in (json['older'] as Map<String, dynamic>? ?? {}).keys)
        int.parse(id),
    },
  );
}

class TeamDetail {
  const TeamDetail({
    required this.team,
    required this.squad,
    this.venue,
    this.founded,
    this.coach,
    this.venueKo,
    this.coachKo,
    this.hasCoachPhoto = false,
    this.lineup,
    this.history,
    this.ratings,
  });

  final Team team;
  final List<Player> squad;
  final String? venue;
  final int? founded;
  final String? coach;
  final String? venueKo;
  final String? coachKo;
  final bool hasCoachPhoto;
  final Lineup? lineup;
  final HeroPhoto? history;
  final MatchRatings? ratings;

  String? get displayVenue => I18n.isEn ? venue : venueKo ?? venue;
  String? get displayCoach => I18n.isEn ? coach : coachKo ?? coach;

  factory TeamDetail.fromJson(Map<String, dynamic> json) => TeamDetail(
    team: Team.fromJson(json),
    squad: (json['squad'] as List? ?? [])
        .map((p) => Player.fromJson(p as Map<String, dynamic>))
        .toList(),
    venue: json['venue'] as String?,
    founded: json['founded'] as int?,
    coach: json['coach'] as String?,
    venueKo: json['venueKo'] as String?,
    coachKo: json['coachKo'] as String?,
    hasCoachPhoto: json['coachPhoto'] == true,
    lineup: json['lineup'] == null
        ? null
        : Lineup.fromJson(json['lineup'] as Map<String, dynamic>),
    ratings: json['ratings'] == null
        ? null
        : MatchRatings.fromJson(json['ratings'] as Map<String, dynamic>),
    history: json['history'] == null
        ? null
        : HeroPhoto.fromJson(json['history'] as Map<String, dynamic>),
  );
}
