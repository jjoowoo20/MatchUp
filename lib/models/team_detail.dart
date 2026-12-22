import '../core/i18n.dart';
import 'lineup.dart';
import 'player.dart';
import 'team.dart';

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
  );
}
