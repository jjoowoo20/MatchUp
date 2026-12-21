import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:match_up/app.dart';

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  testWidgets('하단 탭 5개가 보인다', (tester) async {
    await tester.pumpWidget(const MatchUpApp());

    for (final label in ['홈', '일정', '순위', '선수', '즐겨찾기']) {
      expect(find.text(label), findsWidgets);
    }
  });
}
