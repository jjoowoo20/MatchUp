import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:match_up/app.dart';
import 'package:match_up/core/app_mode.dart';
import 'package:match_up/screens/standings/standings_screen.dart';

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  testWidgets('하단 탭 5개가 보인다', (tester) async {
    await tester.pumpWidget(const MatchUpApp());

    for (final label in ['홈', '일정', '순위', '선수', '즐겨찾기']) {
      expect(find.byTooltip(label), findsOneWidget);
    }
  });

  testWidgets('라이트/다크를 바꾸면 보던 탭 그대로 색만 바뀐다', (tester) async {
    addTearDown(() => AppMode.current.value = Brightness.dark);
    await tester.pumpWidget(const MatchUpApp());
    await tester.tap(find.byTooltip('순위'));
    await tester.pump();
    Color page() => tester
        .widget<Material>(
          find
              .descendant(
                of: find.byType(StandingsScreen),
                matching: find.byType(Material),
              )
              .first,
        )
        .color!;
    final dark = page();

    await tester.tap(find.byTooltip('라이트 모드로').hitTestable());
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(AppMode.isDark, isFalse);
    expect(page(), isNot(dark));
    expect(mainTab.value, MainTabs.standings);
    expect(find.byTooltip('다크 모드로').hitTestable(), findsOneWidget);
    mainTab.value = MainTabs.home;
  });
}
