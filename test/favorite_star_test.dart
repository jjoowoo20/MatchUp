import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:match_up/core/theme.dart';
import 'package:match_up/models/favorite.dart';
import 'package:match_up/screens/auth/login_screen.dart';
import 'package:match_up/services/auth_service.dart';
import 'package:match_up/widgets/favorite_star.dart';

const _yamal = Favorite(
  type: FavoriteType.player,
  targetId: 1,
  name: 'Lamine Yamal',
);
const _barca = Favorite(
  type: FavoriteType.team,
  targetId: 1, // 선수와 번호가 같아도 섞이지 않아야 한다
  name: 'FC Barcelona',
);

void main() {
  FlutterSecureStorage.setMockInitialValues({});

  testWidgets('별: 저장된 것은 노란색, 누르면 바뀌고, 실패하면 되돌아간다', (tester) async {
    final server = <String>{'team/1'}; // 서버에 저장된 즐겨찾기
    var broken = false;

    http.Response reply(Object? body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
    final client = MockClient((req) async {
      final path = req.url.path.replaceFirst(RegExp('^.*/api'), '');
      if (path == '/auth/login') {
        return reply({
          'token': 't',
          'user': {'id': 7, 'email': 'a@example.com', 'nickname': '시험'},
        });
      }
      if (broken && req.method != 'GET') return reply({'error': '고장'}, 503);
      switch (req.method) {
        case 'GET':
          return reply([
            for (final s in server)
              {
                'type': s.split('/').first,
                'targetId': int.parse(s.split('/').last),
                'name': s,
              },
          ]);
        case 'POST':
          final f = jsonDecode(req.body) as Map<String, dynamic>;
          server.add('${f['type']}/${f['targetId']}');
          return reply(f, 201);
        default:
          server.remove(path.replaceFirst('/favorites/', ''));
          return reply(null, 200);
      }
    });

    Color? colorOf(int i) => tester
        .widget<Icon>(
          find.descendant(
            of: find.byType(FavoriteStar).at(i),
            matching: find.byType(Icon),
          ),
        )
        .color;

    await http.runWithClient(() async {
      const app = MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              FavoriteStar(_yamal),
              FavoriteStar(_barca),
              FavoriteStar(_yamal, small: true),
            ],
          ),
        ),
      );

      // 로그인 전: 전부 빈 별이고, 누르면 로그인 화면이 열린다
      await tester.pumpWidget(app);
      expect(find.byIcon(Icons.star_rounded), findsNothing);
      await tester.tap(find.byType(FavoriteStar).first);
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      // 로그인 후: 서버에 있던 구단만 노란색
      await AuthService.instance.login(email: 'a@example.com', password: 'x');
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      expect(colorOf(0), isNot(AppColors.gold));
      expect(colorOf(1), AppColors.gold);

      // 누르면 같은 선수의 별이 모두 노란색, 서버에도 저장
      await tester.tap(find.byType(FavoriteStar).first);
      await tester.pumpAndSettle();
      expect(colorOf(0), AppColors.gold);
      expect(colorOf(2), AppColors.gold);
      expect(server, {'team/1', 'player/1'});

      // 저장에 실패하면 원래대로
      broken = true;
      await tester.tap(find.byType(FavoriteStar).first);
      await tester.pumpAndSettle();
      expect(colorOf(0), AppColors.gold);
      expect(server, contains('player/1'));

      // 다시 누르면 해제
      broken = false;
      await tester.tap(find.byType(FavoriteStar).first);
      await tester.pumpAndSettle();
      expect(colorOf(0), isNot(AppColors.gold));
      expect(colorOf(1), AppColors.gold);
      expect(server, {'team/1'});

      // 로그아웃하면 빈 별
      await AuthService.instance.logout();
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.star_rounded), findsNothing);
    }, () => client);
  });
}
