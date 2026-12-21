import '../core/names_ko.dart';

class Team {
  const Team({
    required this.id,
    required this.name,
    required this.shortName,
    this.tla,
    this.crest,
  });

  final int id;
  final String name;
  final String shortName;
  final String? tla;
  final String? crest; // 엠블럼 이미지 URL

  factory Team.fromJson(Map<String, dynamic> json) => Team(
    id: json['id'] as int,
    // 한국어 모드면 한글 이름 (언어를 바꾸면 화면이 데이터를 다시 받으므로 여기서 바꿔도 됨)
    name: displayTeamName(json['name'] as String),
    shortName: displayTeamName((json['shortName'] ?? json['name']) as String),
    tla: json['tla'] as String?,
    crest: json['crest'] as String?,
  );
}
