import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import 'login_screen.dart';

/// 로그인이 필요한 동작(즐겨찾기 추가 등) 전에 호출.
/// 이미 로그인돼 있으면 true, 아니면 로그인 화면을 띄우고 결과를 돌려준다.
Future<bool> ensureLoggedIn(BuildContext context) async {
  if (AuthService.instance.isLoggedIn) return true;
  return LoginScreen.open(context);
}
