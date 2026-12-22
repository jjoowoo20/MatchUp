import 'i18n.dart';

/// API의 포지션 값을 짧은 표기로 (GK / DF / MF / FW)
String positionLabel(String? position) {
  if (position == null || position.isEmpty) return '-';
  final p = position.toLowerCase();
  if (p.contains('goalkeeper')) return 'GK';
  if (p.contains('back') || p.contains('defen')) return 'DF';
  if (p.contains('midfield')) return 'MF';
  if (p.contains('forward') ||
      p.contains('wing') ||
      p.contains('striker') ||
      p.contains('offence') ||
      p.contains('attack')) {
    return 'FW';
  }
  return position;
}

/// 자세한 포지션 이름 (Right Winger → 오른쪽 윙어)
String positionDetail(String position) => tr(
  const {
        'Goalkeeper': '골키퍼',
        'Defence': '수비수',
        'Centre-Back': '센터백',
        'Left-Back': '왼쪽 풀백',
        'Right-Back': '오른쪽 풀백',
        'Midfield': '미드필더',
        'Defensive Midfield': '수비형 미드필더',
        'Central Midfield': '중앙 미드필더',
        'Attacking Midfield': '공격형 미드필더',
        'Left Midfield': '왼쪽 미드필더',
        'Right Midfield': '오른쪽 미드필더',
        'Offence': '공격수',
        'Left Winger': '왼쪽 윙어',
        'Right Winger': '오른쪽 윙어',
        'Centre-Forward': '중앙 공격수',
        'Second Striker': '세컨드 스트라이커',
      }[position] ??
      position,
  position,
);
