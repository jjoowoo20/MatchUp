import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_up/models/lineup.dart';
import 'package:match_up/screens/team/lineup_pitch.dart';

void main() {
  Map<String, dynamic> player(int n) => {
    'id': n,
    'name': 'Test Player$n',
    'number': n,
  };
  final lineup = Lineup.fromJson({
    'formation': '3-5-2',
    'date': '2026-12-20',
    'matches': 5,
    'used': 4,
    'rows': [
      [player(1)],
      [for (var i = 2; i < 5; i++) player(i)],
      [for (var i = 5; i < 10; i++) player(i)],
      [
        player(10),
        {'id': null, 'name': 'Kylian Mbappé', 'number': null},
      ],
    ],
  });

  testWidgets('좁은 화면에서도 11명이 겹침 오류 없이 나오고, 누르면 선수로 간다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(340, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    int? opened;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LineupPitch(lineup, onTapPlayer: (id) => opened = id),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Player9'), findsOneWidget);
    expect(find.text('음바페'), findsOneWidget); // 성만
    expect(const LineupPlayer(name: 'Vinicius Junior').shortName, '비니시우스');
    expect(const LineupPlayer(name: 'Wataru Endō').shortName, '엔도');
    // 골키퍼가 공격수보다 아래
    expect(
      tester.getCenter(find.text('Player1')).dy,
      greaterThan(tester.getCenter(find.text('Player10')).dy),
    );
    await tester.tap(find.text('Player5'));
    expect(opened, 5);
  });
}
