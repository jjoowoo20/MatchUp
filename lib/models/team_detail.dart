import '../core/i18n.dart';
import 'lineup.dart';
import 'player.dart';
import 'team.dart';

/// 구단의 역사적인 순간 사진 (구단 화면 뒷배경)
class ClubHistory {
  const ClubHistory({
    required this.photo,
    required this.title,
    required this.credit,
    required this.focus,
  });

  final String photo;
  final String title; // "2014년 챔피언스리그 우승"
  final String credit; // 작가 · 라이선스 (꼭 보여줘야 한다)
  final double focus; // 사진의 세로 중심 (0 위 ~ 1 아래)

  factory ClubHistory.fromJson(Map<String, dynamic> json) => ClubHistory(
    photo: json['photo'] as String,
    title: tr(json['titleKo'] as String, json['title'] as String),
    credit: json['credit'] as String,
    focus: (json['focus'] as num).toDouble(),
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
  final ClubHistory? history;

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
    history: json['history'] == null
        ? null
        : ClubHistory.fromJson(json['history'] as Map<String, dynamic>),
  );
}
