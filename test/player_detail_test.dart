import 'package:flutter_test/flutter_test.dart';
import 'package:match_up/core/labels.dart';
import 'package:match_up/models/player_detail.dart';

void main() {
  test('서버 선수 응답을 PlayerDetail 로 변환한다', () {
    final p = PlayerDetail.fromJson({
      'id': 7,
      'name': 'Test Player',
      'position': 'Right Winger',
      'nationality': 'England',
      'dateOfBirth': '2001-09-05',
      'shirtNumber': 7,
      'team': {
        'id': 57,
        'name': 'Arsenal FC',
        'shortName': 'Arsenal',
        'tla': 'ARS',
        'crest': null,
      },
      'stats': {'appearances': 17, 'goals': 8, 'assists': 6},
      'profile': {
        'photo': 'https://example.com/p.png',
        'height': '178 cm',
        'source': 'TheSportsDB',
      },
      'recentMatches': [
        {
          'id': 1,
          'utcDate': '2026-12-18T19:00:00.000Z',
          'status': 'FINISHED',
          'homeTeam': {'id': 57, 'name': 'Arsenal FC'},
          'awayTeam': {'id': 64, 'name': 'Liverpool FC'},
          'score': {'home': 2, 'away': 1},
        },
      ],
    });

    expect(p.team?.shortName, 'Arsenal');
    expect(p.stats?.goals, 8);
    expect(p.stats?.minutesPlayed, isNull); // 무료 플랜에서는 없을 수 있음
    expect(p.profile?.height, '178 cm');
    expect(p.recentMatches.single.homeScore, 2);
    expect(positionLabel(p.position), 'FW');
  });

  test('기록/프로필이 없어도 변환된다', () {
    final p = PlayerDetail.fromJson({
      'id': 1,
      'name': 'No Data',
      'stats': null,
      'profile': null,
    });
    expect(p.stats, isNull);
    expect(p.profile, isNull);
    expect(p.recentMatches, isEmpty);
    expect(p.age, isNull);
  });
}
