import 'team.dart';

class Standing {
  const Standing({
    required this.position,
    required this.team,
    required this.playedGames,
    required this.won,
    required this.draw,
    required this.lost,
    required this.points,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.goalDifference,
  });

  final int position;
  final Team team;
  final int playedGames;
  final int won;
  final int draw;
  final int lost;
  final int points;
  final int goalsFor;
  final int goalsAgainst;
  final int goalDifference;

  factory Standing.fromJson(Map<String, dynamic> json) => Standing(
    position: json['position'] as int,
    team: Team.fromJson(json['team'] as Map<String, dynamic>),
    playedGames: json['playedGames'] as int,
    won: json['won'] as int,
    draw: json['draw'] as int,
    lost: json['lost'] as int,
    points: json['points'] as int,
    goalsFor: json['goalsFor'] as int,
    goalsAgainst: json['goalsAgainst'] as int,
    goalDifference: json['goalDifference'] as int,
  );
}
