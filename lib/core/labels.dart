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
