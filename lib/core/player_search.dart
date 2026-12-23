import 'names_ko.dart';

/// 선수 이름 찾기. 한글·영어, 띄어쓰기나 악센트가 달라도, 초성(ㅇㅂㅍ)만 쳐도 찾는다.
/// 0 = 이름이나 성이 통째로 같음, 1 = 이름 맨 앞부터 같음, 2 = 중간 낱말부터 같음,
/// 3 = 이름 안에 들어 있음, null = 다름
int? matchPlayerName(String name, String query) {
  final q = searchKey(query);
  if (q.isEmpty) return null;
  int? best;
  for (final n in [name, ?koPlayer(name)]) {
    final words = n
        .split(RegExp(r"[\s\-']+"))
        .map(searchKey)
        .where((w) => w.isNotEmpty)
        .toList();
    for (var i = 0; i < words.length; i++) {
      if (_startsWith(words.skip(i).join(), q)) {
        final exact = words.any((w) => _same(w, q)) || _same(words.join(), q);
        final score = exact ? 0 : (i == 0 ? 1 : 2);
        if (best == null || score < best) best = score;
        break;
      }
    }
    if (best == null && q.length > 1) {
      final whole = words.join();
      for (var i = 1; i < whole.length && best == null; i++) {
        if (_startsWith(whole.substring(i), q)) best = 3;
      }
    }
  }
  return best;
}

const _initials = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ';
const _hangul = 0xAC00;

bool _same(String text, String q) =>
    text.length == q.length && _startsWith(text, q);

bool _startsWith(String text, String q) {
  if (q.length > text.length) return false;
  for (var i = 0; i < q.length; i++) {
    if (!_sameChar(text[i], q[i], last: i == q.length - 1)) return false;
  }
  return true;
}

bool _sameChar(String t, String q, {required bool last}) {
  if (t == q) return true;
  final code = t.codeUnitAt(0) - _hangul;
  if (code < 0 || code >= 11172) return false;
  if (_initials.contains(q)) return _initials[code ~/ 588] == q;
  // 아직 받침을 안 친 마지막 글자: "소" 까지 쳐도 "손흥민" 이 나오게
  final typed = q.codeUnitAt(0) - _hangul;
  return last &&
      typed >= 0 &&
      typed < 11172 &&
      typed % 28 == 0 &&
      code ~/ 28 == typed ~/ 28;
}
