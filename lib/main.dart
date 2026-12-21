import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ko'); // 날짜를 "12월 22일 (화)" 형태로 표시
  await AuthService.instance.restore(); // 저장된 로그인 불러오기
  runApp(const MatchUpApp());
  AuthService.instance.verify(); // 토큰이 아직 유효한지 서버에 확인 (기다리지 않음)
}
