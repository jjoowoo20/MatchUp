import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // 프리미어리그 느낌의 보라색 계열
  static const Color seed = Color(0xFF37003C);

  static ThemeData get light => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: seed),
    useMaterial3: true,
    appBarTheme: const AppBarTheme(centerTitle: true),
  );
}
