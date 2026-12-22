import '../core/names_ko.dart';

/// 포메이션 안의 선수 한 명
class LineupPlayer {
  const LineupPlayer({
    required this.name,
    this.id,
    this.dateOfBirth,
    this.number,
  });

  final int? id; // 구단 명단에서 못 찾은 선수는 없음 (이름만 보여준다)
  final String name;
  final String? dateOfBirth;
  final int? number;

  /// 자리가 좁아서 성만: "킬리안 음바페" → "음바페", "프렝키 더 용" → "더 용"
  String get shortName {
    final full = displayPlayerName(name).trim();
    final space = full.indexOf(' ');
    if (space < 0) return full;
    final first = full.substring(0, space);
    final last = full.substring(space + 1);
    if (full == 'Lee Jaesung') return first;
    return last == '주니어' || _surnameFirst.contains(first) ? first : last;
  }

  /// 성이 앞에 오는 선수 ("엔도 와타루" → "엔도", 영어 모드의 "Hwang Heechan" → "Hwang")
  static const _surnameFirst = {
    '니시야',
    'Hwang', 'Jeong', //
    '가마다', '구보', '굴라치', '다나카', '도미야스', '마쓰오카', '마에다', '모리타', //
    '미토마',
    '마치다',
    '가와사키',
    '야마모토',
    '고토',
    '하시오카',
    '이타쿠라',
    '우노',
    '고스기',
    '도안',
    '스가와라',
    '마치노',
    '사노',
    '사카모토',
    '사토',
    '스즈키',
    '엔도',
    '와타나베',
    '우에다',
    '이토',
  };

  factory LineupPlayer.fromJson(Map<String, dynamic> json) => LineupPlayer(
    id: json['id'] as int?,
    name: json['name'] as String,
    dateOfBirth: json['dateOfBirth'] as String?,
    number: json['number'] as int?,
  );
}

/// 구단의 주 포메이션과 주전 라인업 (최근 실제 선발 기준)
class Lineup {
  const Lineup({
    required this.formation,
    required this.date,
    required this.rows,
    required this.matches,
    required this.used,
  });

  final String formation; // "4-2-3-1"
  final String date; // 이 선발로 나온 경기 날짜
  final int matches; // 살펴본 최근 경기 수
  final int used; // 그중 이 포메이션을 쓴 경기 수
  final List<List<LineupPlayer>> rows; // 골키퍼부터, 각 줄은 왼쪽부터

  factory Lineup.fromJson(Map<String, dynamic> json) => Lineup(
    formation: json['formation'] as String,
    date: json['date'] as String,
    matches: json['matches'] as int,
    used: json['used'] as int,
    rows: [
      for (final row in json['rows'] as List)
        [
          for (final p in row as List)
            LineupPlayer.fromJson(p as Map<String, dynamic>),
        ],
    ],
  );
}
