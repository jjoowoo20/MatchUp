import 'names_ko.dart';

/// 검색에 쓸 수 있게 미리 다듬어 둔 이름. 선수가 3천 명이 넘어서, 글자를 칠 때마다
/// 다시 다듬으면 느리다 → 명단을 받을 때 한 번만 만든다
class PlayerSearchName {
  PlayerSearchName(String name)
    : _names = [
        for (final n in [name, ?koPlayer(name)]) _Name(n),
      ];

  final List<_Name> _names;

  /// 0 = 이름이나 성이 통째로 같음, 1 = 이름 맨 앞부터 같음, 2 = 중간 낱말부터 같음,
  /// 3 = 이름 안에 들어 있음, null = 다름. [q] 는 [searchKey] 로 다듬은 검색어
  int? match(String q) {
    if (q.isEmpty) return null;
    int? best;
    for (final n in _names) {
      for (var i = 0; i < n.starts.length; i++) {
        if (_matchesAt(n.whole, n.starts[i], q)) {
          final exact = n.words.any((w) => _same(w, q)) || _same(n.whole, q);
          final score = exact ? 0 : (i == 0 ? 1 : 2);
          if (best == null || score < best) best = score;
          break;
        }
      }
      if (best == null && q.length > 1) {
        for (var i = 1; i < n.whole.length && best == null; i++) {
          if (_matchesAt(n.whole, i, q)) best = 3;
        }
      }
    }
    return best;
  }
}

class _Name {
  _Name(String name)
    : words = name
          .split(_separators)
          .map(searchKey)
          .where((w) => w.isNotEmpty)
          .toList() {
    whole = words.join();
    var at = 0;
    for (final w in words) {
      starts.add(at);
      at += w.length;
    }
  }

  static final _separators = RegExp(r"[\s\-']+");

  final List<String> words;
  late final String whole; // 낱말을 붙인 것
  final starts = <int>[]; // whole 에서 낱말이 시작하는 자리
}

/// 선수 이름 찾기. 한글·영어, 띄어쓰기나 악센트가 달라도, 초성(ㅇㅂㅍ)만 쳐도 찾는다
int? matchPlayerName(String name, String query) =>
    PlayerSearchName(name).match(searchKey(query));

const _initials = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ';
const _hangul = 0xAC00;

bool _same(String text, String q) =>
    text.length == q.length && _matchesAt(text, 0, q);

bool _matchesAt(String text, int at, String q) {
  if (q.length > text.length - at) return false;
  for (var i = 0; i < q.length; i++) {
    if (!_sameChar(
      text.codeUnitAt(at + i),
      q.codeUnitAt(i),
      last: i == q.length - 1,
    )) {
      return false;
    }
  }
  return true;
}

bool _sameChar(int t, int q, {required bool last}) {
  if (t == q) return true;
  final code = t - _hangul;
  if (code < 0 || code >= 11172) return false;
  if (_initials.codeUnitAt(code ~/ 588) == q) return true;
  // 아직 받침을 안 친 마지막 글자: "소" 까지 쳐도 "손흥민" 이 나오게
  final typed = q - _hangul;
  return last &&
      typed >= 0 &&
      typed < 11172 &&
      typed % 28 == 0 &&
      code ~/ 28 == typed ~/ 28;
}
