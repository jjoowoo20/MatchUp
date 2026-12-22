import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/app_mode.dart';
import 'core/i18n.dart';
import 'core/league.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 날짜를 "12월 22일 (화)" / "Dec 22 (Tue)" 형태로 표시
  await initializeDateFormatting('ko');
  await initializeDateFormatting('en');
  await I18n.load(); // 저장해 둔 언어 (한국어/영어)
  await AppMode.load(); // 라이트/다크 모드
  await LeagueState.load(); // 마지막으로 보던 리그
  await AuthService.instance.restore(); // 저장된 로그인 불러오기
  runApp(const MatchUpApp());
  AuthService.instance.verify(); // 토큰이 아직 유효한지 서버에 확인 (기다리지 않음)
}
