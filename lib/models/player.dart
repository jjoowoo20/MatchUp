import 'team.dart';
import '../core/names_ko.dart';

class Player {
  const Player({
    required this.id,
    required this.name,
    this.position,
    this.nationality,
    this.dateOfBirth,
    this.shirtNumber,
    this.photo,
  });

  final int id;
  final String name;
  final String? position;
  final String? nationality;
  final String? dateOfBirth;
  final int? shirtNumber;
  final String? photo; // 얼굴 사진 URL (데이터 제공자가 주는 경우)

  /// 화면에 보일 이름 (한국어 모드면 한글). 사진 찾기에는 원래 [name] 사용
  String get displayName => displayPlayerName(name);

  factory Player.fromJson(Map<String, dynamic> json) => Player(
    id: json['id'] as int,
    name: json['name'] as String,
    position: json['position'] as String?,
    nationality: json['nationality'] as String?,
    dateOfBirth: json['dateOfBirth'] as String?,
    shirtNumber: json['shirtNumber'] as int?,
    photo: json['photo'] as String?,
  );
}

/// 득점/도움 랭킹 한 줄
class PlayerStat {
  const PlayerStat({
    required this.player,
    required this.team,
    required this.goals,
    required this.assists,
    required this.playedMatches,
  });

  final Player player;
  final Team team;
  final int goals;
  final int assists;
  final int playedMatches;

  factory PlayerStat.fromJson(Map<String, dynamic> json) => PlayerStat(
    player: Player.fromJson(json['player'] as Map<String, dynamic>),
    team: Team.fromJson(json['team'] as Map<String, dynamic>),
    goals: (json['goals'] ?? 0) as int,
    assists: (json['assists'] ?? 0) as int,
    playedMatches: (json['playedMatches'] ?? 0) as int,
  );
}
