import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_up/screens/auth/login_screen.dart';
import 'package:match_up/screens/auth/register_screen.dart';
import 'package:match_up/screens/favorites/favorites_screen.dart';

void main() {
  testWidgets('로그인: 빈 값으로 제출하면 검증 메시지', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.tap(find.widgetWithText(FilledButton, '로그인'));
    await tester.pump();
    expect(find.text('이메일을 입력하세요'), findsOneWidget);
    expect(find.text('비밀번호를 입력하세요'), findsOneWidget);
  });

  testWidgets('회원가입: 서버와 같은 입력 규칙', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'not-an-email');
    await tester.enterText(fields.at(1), 'a');
    await tester.enterText(fields.at(2), 'short');
    await tester.enterText(fields.at(3), 'different');
    await tester.tap(find.widgetWithText(FilledButton, '가입하기'));
    await tester.pump();
    expect(find.text('이메일 형식이 올바르지 않습니다'), findsOneWidget);
    expect(find.text('닉네임은 2~20자로 입력하세요'), findsOneWidget);
    expect(find.text('비밀번호는 8~72자로 입력하세요'), findsOneWidget);
    expect(find.text('비밀번호가 일치하지 않습니다'), findsOneWidget);
  });

  testWidgets('즐겨찾기: 로그인 전에는 로그인 안내', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FavoritesScreen()));
    expect(find.text('로그인 / 회원가입'), findsOneWidget);
  });
}
