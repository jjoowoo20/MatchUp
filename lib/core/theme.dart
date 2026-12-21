import 'package:flutter/material.dart';

/// 앱 전체 색상. 화면에서 색을 직접 쓰지 말고 여기 것을 사용.
class AppColors {
  AppColors._();

  static const purple = Color(0xFF38003C); // 메인 (진한 보라)
  static const purpleLight = Color(0xFF5B1A66);
  static const accent = Color(0xFF00FF85); // 보라 배경 위 강조 (라임)
  static const accentDark = Color(0xFF00A859); // 흰 배경 위 강조
  static const live = Color(0xFFE90052);
  static const background = Color(0xFFF4F2F7);
  static const ink = Color(0xFF1C1520);
  static const muted = Color(0xFF7A7280);
  static const line = Color(0xFFECE8F0);

  // 순위표 구역
  static const championsLeague = Color(0xFF2962FF);
  static const europaLeague = Color(0xFFFF8F00);
  static const relegation = Color(0xFFE53935);

  static const headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF38003C), Color(0xFF5B1A66), Color(0xFF2A0D5E)],
  );

  /// 엠블럼이 없을 때 쓰는 팀별 색 (id 로 고정)
  static const _teamPalette = [
    Color(0xFF5B1A66),
    Color(0xFF1565C0),
    Color(0xFFC62828),
    Color(0xFF00897B),
    Color(0xFFEF6C00),
    Color(0xFF283593),
    Color(0xFF6A1B9A),
    Color(0xFF2E7D32),
  ];
  static Color teamColor(int id) => _teamPalette[id % _teamPalette.length];
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.purple,
      primary: AppColors.purple,
      secondary: AppColors.accentDark,
      surface: Colors.white,
      error: AppColors.relegation,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    final text = base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    );
    final rounded12 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: text.copyWith(
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        // 텍스트 테마에서 파생해야 앱 기본 글꼴을 그대로 사용
        titleTextStyle: text.titleLarge?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.purple.withValues(alpha: 0.10),
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? AppColors.purple
                : AppColors.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: s.contains(WidgetState.selected)
                ? AppColors.purple
                : AppColors.muted,
          ),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.purple,
        unselectedLabelColor: AppColors.muted,
        indicatorColor: AppColors.purple,
        labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        dividerColor: Colors.transparent,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        space: 1,
        thickness: 1,
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.background,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        labelStyle: const TextStyle(fontSize: 13, color: AppColors.ink),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.purple, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: rounded12,
          textStyle: text.labelLarge?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: rounded12,
      ),
    );
  }
}
