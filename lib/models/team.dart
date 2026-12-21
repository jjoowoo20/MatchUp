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
    name: json['name'] as String,
    shortName: (json['shortName'] ?? json['name']) as String,
    tla: json['tla'] as String?,
    crest: json['crest'] as String?,
  );
}
