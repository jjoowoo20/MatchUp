import 'package:flutter/material.dart';

/// 앱 전체 색상. 화면에서 색을 직접 쓰지 말고 여기 것을 사용.
/// 컨셉: 축구 게임 메뉴 화면 같은 다크 네이비 + 네온 라임.
class AppColors {
  AppColors._();

  static const background = Color(0xFF070B14); // 화면 배경
  static const panel = Color(0xFF111827); // 카드/패널
  static const panelHigh = Color(0xFF1A2236); // 패널 안의 강조 영역
  static const line = Color(0xFF243049); // 테두리, 구분선
  static const ink = Color(0xFFEAF0FA); // 기본 글자
  static const muted = Color(0xFF8A94A8); // 보조 글자

  static const accent = Color(0xFF00FF85); // 네온 라임 (주 강조)
  static const cyan = Color(0xFF00D1FF); // 보조 강조
  static const gold = Color(0xFFF5C542);
  static const silver = Color(0xFFC9D3E0);
  static const bronze = Color(0xFFD08A4E);
  static const live = Color(0xFFFF2D55);

  // 순위표 구역
  static const championsLeague = Color(0xFF3D7BFF);
  static const europaLeague = Color(0xFFFF9F1C);
  static const relegation = Color(0xFFFF4757);

  // 포지션 색 (게임 카드 느낌)
  static const gk = Color(0xFFFFB020);
  static const df = Color(0xFF00B4FF);
  static const mf = Color(0xFF00E676);
  static const fw = Color(0xFFFF4D6D);

  static Color position(String label) => switch (label) {
    'GK' => gk,
    'DF' => df,
    'MF' => mf,
    'FW' => fw,
    _ => muted,
  };

  /// 상세 화면 상단 히어로 배경
  static const headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B1A2E), Color(0xFF0A2A2A), Color(0xFF070B14)],
  );

  /// 패널 테두리 (위쪽만 네온으로 빛나게)
  static const edgeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xAA00FF85), Color(0x3300D1FF), Color(0x11243049)],
  );

  /// 엠블럼이 없을 때 쓰는 팀별 색 (id 로 고정)
  static const _teamPalette = [
    Color(0xFF3D7BFF),
    Color(0xFFFF4D6D),
    Color(0xFF00C2A8),
    Color(0xFFFF9F1C),
    Color(0xFF9B5DE5),
    Color(0xFF00B4FF),
    Color(0xFFE5383B),
    Color(0xFF2EC4B6),
  ];
  static Color teamColor(int id) => _teamPalette[id % _teamPalette.length];
}

/// 게임 HUD 느낌의 숫자/제목 스타일 (굵게 + 기울임 + 넓은 자간)
class AppText {
  AppText._();

  static TextStyle hud(
    double size, {
    Color color = AppColors.ink,
    FontWeight weight = FontWeight.w900,
  }) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    fontStyle: FontStyle.italic,
    color: color,
    height: 1.0,
    letterSpacing: 0.5,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// 작은 영문 대문자 라벨 (예: "MATCHDAY", "GOALS")
  static const caps = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.6,
    color: AppColors.muted,
  );
}

/// 모서리를 사선으로 자른 게임풍 모양
BeveledRectangleBorder gameShape({double cut = 12, BorderSide? side}) =>
    BeveledRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(cut),
        bottomRight: Radius.circular(cut),
      ),
      side: side ?? const BorderSide(color: AppColors.line),
    );

class AppTheme {
  AppTheme._();

  static ThemeData get light => dark; // 기존 코드 호환용

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.dark,
      primary: AppColors.accent,
      onPrimary: AppColors.background,
      secondary: AppColors.cyan,
      surface: AppColors.panel,
      onSurface: AppColors.ink,
      error: AppColors.relegation,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    final text = base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    );
    final shape = gameShape(cut: 10, side: BorderSide.none);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      textTheme: text.copyWith(
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w900),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          color: AppColors.ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.panel,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: gameShape(),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.muted,
        subtitleTextStyle: TextStyle(color: AppColors.muted, fontSize: 12),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF0A0F1C),
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.accent.withValues(alpha: 0.14),
        indicatorShape: shape,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? AppColors.accent
                : AppColors.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w500,
            color: s.contains(WidgetState.selected)
                ? AppColors.accent
                : AppColors.muted,
          ),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.accent,
        unselectedLabelColor: AppColors.muted,
        indicatorColor: AppColors.accent,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 15,
          fontStyle: FontStyle.italic,
        ),
        dividerColor: AppColors.line,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        space: 1,
        thickness: 1,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.ink),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.accent),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.panel,
        labelStyle: const TextStyle(color: AppColors.muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.background,
          disabledBackgroundColor: AppColors.panelHigh,
          minimumSize: const Size.fromHeight(52),
          shape: shape,
          textStyle: text.labelLarge?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            letterSpacing: 0.5,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.panel,
        shape: gameShape(cut: 14),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.panelHigh,
        shape: gameShape(cut: 8),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.panelHigh,
        contentTextStyle: const TextStyle(color: AppColors.ink),
        shape: gameShape(
          cut: 8,
          side: const BorderSide(color: AppColors.accent),
        ),
      ),
    );
  }
}
