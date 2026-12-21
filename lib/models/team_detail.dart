import 'player.dart';
import 'team.dart';

class TeamDetail {
  const TeamDetail({
    required this.team,
    required this.squad,
    this.venue,
    this.founded,
    this.coach,
  });

  final Team team;
  final List<Player> squad;
  final String? venue;
  final int? founded;
  final String? coach;

  factory TeamDetail.fromJson(Map<String, dynamic> json) => TeamDetail(
    team: Team.fromJson(json),
    squad: (json['squad'] as List? ?? [])
        .map((p) => Player.fromJson(p as Map<String, dynamic>))
        .toList(),
    venue: json['venue'] as String?,
    founded: json['founded'] as int?,
    coach: json['coach'] as String?,
  );
}
