import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:match_up/app.dart';
import 'package:match_up/core/player_search.dart';

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  test('이름이나 성이 통째로 같으면 맨 위', () {
    expect(matchPlayerName('Kylian Mbappé', 'mbappe'), 0);
    expect(matchPlayerName('Kylian Mbappé', '음바페'), 0);
    expect(matchPlayerName('Kylian Mbappé', '킬리안음바페'), 0);
    expect(matchPlayerName('Martin Ødegaard', 'odegaard'), 0);
  });

  test('앞부분, 중간 낱말, 가운데 글자로도 찾는다', () {
    expect(matchPlayerName('Vinicius Junior', '비니시'), 1);
    expect(matchPlayerName('Vinicius Junior', 'VINI'), 1);
    expect(matchPlayerName('Jude Bellingham', 'belling'), 2);
    expect(matchPlayerName('Jude Bellingham', 'lingham'), 3);
  });

  test('초성과 치는 중인 글자로도 찾는다', () {
    expect(matchPlayerName('Kylian Mbappé', 'ㅇㅂㅍ'), 0);
    expect(matchPlayerName('Kylian Mbappé', '음ㅂ'), 2);
    expect(matchPlayerName('Kylian Mbappé', '으'), 2);
  });

  test('다른 이름은 안 나온다', () {
    expect(matchPlayerName('Jude Bellingham', '음바페'), isNull);
    expect(matchPlayerName('Jude Bellingham', '  '), isNull);
    expect(matchPlayerName('Jude Bellingham', '!!'), isNull);
  });

  testWidgets('좁은 휴대폰에서도 홈 위쪽이 넘치지 않고, 돋보기로 검색 화면이 열린다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MatchUpApp());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.search_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
