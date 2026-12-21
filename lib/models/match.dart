import 'team.dart';

enum MatchStatus { scheduled, live, finished, other }

class Match {
  const Match({
    required this.id,
    required this.utcDate,
    required this.status,
    required this.homeTeam,
    required this.awayTeam,
    this.matchday,
    this.homeScore,
    this.awayScore,
  });

  final int id;
  final DateTime utcDate;
  final MatchStatus status;
  final int? matchday;
  final Team homeTeam;
  final Team awayTeam;
  final int? homeScore;
  final int? awayScore;

  factory Match.fromJson(Map<String, dynamic> json) => Match(
    id: json['id'] as int,
    utcDate: DateTime.parse(json['utcDate'] as String),
    status: _parseStatus(json['status'] as String?),
    matchday: json['matchday'] as int?,
    homeTeam: Team.fromJson(json['homeTeam'] as Map<String, dynamic>),
    awayTeam: Team.fromJson(json['awayTeam'] as Map<String, dynamic>),
    homeScore: json['score']?['home'] as int?,
    awayScore: json['score']?['away'] as int?,
  );

  static MatchStatus _parseStatus(String? s) => switch (s) {
    'SCHEDULED' || 'TIMED' => MatchStatus.scheduled,
    'IN_PLAY' || 'PAUSED' || 'LIVE' => MatchStatus.live,
    'FINISHED' => MatchStatus.finished,
    _ => MatchStatus.other,
  };
}
