import 'package:flutter_test/flutter_test.dart';
import 'package:match_up/core/i18n.dart';
import 'package:match_up/core/labels.dart';
import 'package:match_up/core/names_ko.dart';
import 'package:match_up/models/career.dart';
import 'package:match_up/models/team.dart';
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

    expect(p.team?.shortName, '아스널'); // 기본 한국어 모드는 한글 구단 이름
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

  test('클럽 경력을 기간·임대·현재 팀까지 변환한다', () {
    final p = PlayerDetail.fromJson({
      'id': 1,
      'name': 'X',
      'career': [
        {
          'name': {'en': 'AS Monaco FC', 'ko': 'AS 모나코 FC'},
          'from': '2015',
          'to': '2018-07',
          'ended': true,
          'appearances': 41,
          'goals': 16,
        },
        {
          'name': {'en': 'Some Club', 'ko': null},
          'from': '2017',
          'to': '2018',
          'loan': true,
        },
        {
          'name': {'en': 'Real Madrid CF', 'ko': null},
          'teamId': 86,
          'from': '2024',
          'current': true,
        },
        {
          'name': {'en': 'No Dates', 'ko': null},
        },
      ],
    });
    expect(p.career.map((c) => c.period), [
      '2015 ~ 2018.07',
      '2017 ~ 2018',
      '2024 ~ 현재',
      '기간 정보 없음',
    ]);
    expect(p.career[0].team.name, contains('모나코'));
    String national(String en) => CareerSpell.fromJson({
      'name': {'en': en, 'ko': null},
    }).team.name;
    expect(
      national('Belgium national under-21 football team'),
      '벨기에 U-21 국가대표팀',
    );
    expect(national('Netherlands U15'), '네덜란드 U-15 국가대표팀');
    expect(national('France national football team'), '프랑스 국가대표팀');
    expect(national('Spain Olympic football team'), '스페인 올림픽대표팀');
    expect(national('FC Porto B'), '포르투 B');
    expect(p.career[1].loan, isTrue);
    expect(p.career[2].team.name, '레알 마드리드');
    expect(p.career[2].team.crest, endsWith('/86.png'));
  });

  test('영어 모드에서는 원래 이름, 한국어 모드에서는 한글 이름', () {
    const json = {'id': 64, 'name': 'Liverpool FC', 'shortName': 'Liverpool'};
    I18n.lang.value = AppLang.en;
    expect(Team.fromJson(json).shortName, 'Liverpool');
    I18n.lang.value = AppLang.ko;
    expect(displayPlayerName('João Pedro'), '주앙 페드루');
    expect(Team.fromJson(json).shortName, '리버풀');
  });
}
