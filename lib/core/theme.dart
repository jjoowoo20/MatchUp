import 'package:flutter/material.dart';

import 'app_mode.dart';

/// 앱 전체 색상. 화면에서 색을 직접 쓰지 말고 여기 것을 사용.
/// 컨셉: 위쪽에서 초록→파랑 빛이 내려오는 화면 + 청록 강조색 + 둥근 유리 카드.
/// 라이트/다크 모드에 따라 값이 달라지므로 const 로 쓰지 않는다.
class AppColors {
  AppColors._();

  static Color _pick(int dark, int light) =>
      Color(AppMode.isDark ? dark : light);

  static Color get background => _pick(0xFF050909, 0xFFF1F7F5); // 화면 배경
  static Color get panel => _pick(0xFF121918, 0xFFFFFFFF); // 카드/패널
  static Color get panelHigh => _pick(0xFF1D2726, 0xFFE4F0ED); // 패널 안의 강조 영역
  static Color get line => _pick(0xFF25302F, 0xFFD5E4E0); // 테두리, 구분선
  static Color get ink => _pick(0xFFF4FAF9, 0xFF0D1F1C); // 기본 글자
  static Color get muted => _pick(0xFF94A3A1, 0xFF566965); // 보조 글자

  static Color get accent => _pick(0xFF46CFC1, 0xFF087F73); // 청록 (주 강조)
  static Color get onAccent => _pick(0xFF03201D, 0xFFFFFFFF); // 청록 위의 글자
  static Color get cyan => _pick(0xFF4DB8FF, 0xFF0B74B8); // 보조 강조
  static const gold = Color(0xFFF5C542);
  static const silver = Color(0xFFC9D3E0);
  static const bronze = Color(0xFFD08A4E);
  static Color get live => _pick(0xFFFF4B6B, 0xFFD6203F);

  /// 빛나는 배경 위에 얹는 반투명 유리
  static Color get glass => _pick(0x1FFFFFFF, 0xB3FFFFFF);
  static Color get glassLine => _pick(0x1FFFFFFF, 0x33087F73);

  // 순위표 구역
  static Color get championsLeague => _pick(0xFF5B92FF, 0xFF2459D6);
  static Color get europaLeague => _pick(0xFFFFA733, 0xFFB86200);
  static Color get relegation => _pick(0xFFFF5C6A, 0xFFCF2437);

  // 포지션 색
  static Color get gk => _pick(0xFFFFB83D, 0xFFA86400);
  static Color get df => _pick(0xFF4DB8FF, 0xFF0B6BB0);
  static Color get mf => _pick(0xFF4FD98F, 0xFF0B7F4A);
  static Color get fw => _pick(0xFFFF6B85, 0xFFCB2348);

  static Color position(String label) => switch (label) {
    'GK' => gk,
    'DF' => df,
    'MF' => mf,
    'FW' => fw,
    _ => muted,
  };

  /// 화면 위쪽에서 내려오는 빛 (왼쪽 초록 → 오른쪽 파랑)
  static List<Color> get glow => AppMode.isDark
      ? const [Color(0xFF4DB886), Color(0xFF1C8C8C), Color(0xFF0C6FB4)]
      : const [Color(0xFF9FE6C4), Color(0xFFA5E4E0), Color(0xFFA6D3F5)];

  /// 카드 아래쪽으로 은은하게 번지는 청록빛
  static LinearGradient get cardGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: const [0, 0.62, 1],
    colors: AppMode.isDark
        ? const [Color(0xFF171E1D), Color(0xFF131B1A), Color(0xFF17453F)]
        : const [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0xFFD3F0EA)],
  );

  /// 엠블럼이 없을 때 쓰는 팀별 색 (id 로 고정)
  static const _teamPalette = [
    Color(0xFF3D7BFF),
    Color(0xFFE94F6B),
    Color(0xFF00A892),
    Color(0xFFE58A12),
    Color(0xFF9B5DE5),
    Color(0xFF1596D1),
    Color(0xFFE5383B),
    Color(0xFF2EA79B),
  ];
  static Color teamColor(int id) => _teamPalette[id % _teamPalette.length];
}

/// 숫자/제목 스타일
class AppText {
  AppText._();

  static TextStyle hud(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w800,
  }) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color ?? AppColors.ink,
    height: 1.0,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// 작은 라벨 (예: "GOALS")
  static TextStyle get caps => TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
    color: AppColors.muted,
  );
}

/// 둥근 모양. 작은 표시(뱃지·칩)는 [pill], 카드는 [appShape]
OutlinedBorder appShape({double radius = 24, BorderSide? side}) =>
    RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: side ?? BorderSide(color: AppColors.line),
    );

OutlinedBorder pill({BorderSide side = BorderSide.none}) =>
    StadiumBorder(side: side);

/// 떠 있는 하단 메뉴에 가리지 않게 목록 끝에 두는 여백
double bottomSpace(BuildContext context) =>
    24 + MediaQuery.paddingOf(context).bottom;

/// 한글은 앱에 넣어 둔 글꼴로 (pubspec.yaml)
const fontFallback = ['NotoSansKR'];

class AppTheme {
  AppTheme._();

  static ThemeData get current {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: AppMode.current.value,
      primary: AppColors.accent,
      onPrimary: AppColors.onAccent,
      secondary: AppColors.cyan,
      surface: AppColors.panel,
      onSurface: AppColors.ink,
      error: AppColors.relegation,
    );
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamilyFallback: fontFallback,
    );
    final text = base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    );
    OutlineInputBorder field(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      textTheme: text.copyWith(
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.panel,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: appShape(),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.muted,
        subtitleTextStyle: TextStyle(
          color: AppColors.muted,
          fontSize: 12,
          fontFamilyFallback: fontFallback,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.onAccent,
        unselectedLabelColor: AppColors.muted,
        indicator: ShapeDecoration(color: AppColors.accent, shape: pill()),
        indicatorSize: TabBarIndicatorSize.tab,
        splashBorderRadius: BorderRadius.circular(99),
        labelStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 15,
          fontFamilyFallback: fontFallback,
        ),
        dividerColor: Colors.transparent,
      ),
      dividerTheme: DividerThemeData(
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
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.accent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.panel,
        labelStyle: TextStyle(
          color: AppColors.muted,
          fontFamilyFallback: fontFallback,
        ),
        border: field(AppColors.line),
        enabledBorder: field(AppColors.line),
        focusedBorder: field(AppColors.accent, 1.5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          disabledBackgroundColor: AppColors.panelHigh,
          minimumSize: const Size.fromHeight(52),
          shape: pill(),
          textStyle: text.labelLarge?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.panel,
        shape: appShape(),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.panelHigh,
        shape: appShape(radius: 18),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.panelHigh,
        contentTextStyle: TextStyle(
          color: AppColors.ink,
          fontFamilyFallback: fontFallback,
        ),
        shape: appShape(radius: 18, side: BorderSide(color: AppColors.accent)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: ShapeDecoration(color: AppColors.panelHigh, shape: pill()),
        textStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 12,
          fontFamilyFallback: fontFallback,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
    );
  }
}
