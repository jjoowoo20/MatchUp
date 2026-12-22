import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:match_up/app.dart';
import 'package:match_up/core/league.dart';
import 'package:match_up/core/names_ko.dart';
import 'package:match_up/services/football_service.dart';
import 'package:match_up/widgets/league_tabs.dart';

void main() {
  setUpAll(() => initializeDateFormatting('ko'));
  tearDown(() => LeagueState.current.value = League.premierLeague);

  testWidgets('리그 탭을 누르면 그 리그로 바뀐다', (tester) async {
    await tester.pumpWidget(const MatchUpApp());
    expect(FootballService().league, 'PL');

    await tester.tap(find.text('라리가').first);
    await tester.pump();
    expect(LeagueState.current.value, League.laLiga);
    expect(FootballService().league, 'PD');
    expect(find.byKey(const ValueKey('home-PD')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-PL')), findsNothing);
  });

  testWidgets('휴대폰에서는 리그 탭을 옆으로 넘기고, 고른 리그가 보인다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    LeagueState.current.value = League.kLeague;
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: LeagueTabs())),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('K리그1')).right, lessThan(360));
    expect(tester.getRect(find.text('프리미어리그')).left, lessThan(0));
  });

  testWidgets('마우스로 끌어서 가로 목록을 넘길 수 있다', (tester) async {
    await tester.pumpWidget(const MatchUpApp());
    final context = tester.element(find.byType(MainShell));
    final behavior = ScrollConfiguration.of(context);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        scrollBehavior: behavior,
        home: ListView.builder(
          controller: controller,
          scrollDirection: Axis.horizontal,
          itemCount: 30,
          itemBuilder: (_, i) => SizedBox(width: 200, child: Text('$i')),
        ),
      ),
    );
    await tester.drag(
      find.byType(ListView),
      const Offset(-300, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    expect(controller.offset, greaterThan(200));
  });

  test('새 리그 구단도 한글 이름이 있다', () {
    for (final n in [
      'FC Barcelona',
      'Barça',
      'Atleti',
      'FK Bodø/Glimt',
      'ŠK Slovan Bratislava', //
      'Sl. Bratislava',
      'Fenerbahçe SK',
      'FC Bayern München',
      'RC Deportivo La Coruña',
      '1. FC Köln',
      '1. FSV Mainz 05',
      "M'gladbach",
      'SV 07 Elversberg',
      'ACF Fiorentina',
      'Bologna FC 1909',
      'US Sassuolo Calcio',
      'Venezia FC',
      'Ulsan HD',
      'Jeonbuk Hyundai Motors',
    ]) {
      expect(koTeam(n), isNotNull, reason: n);
    }
  });
}
