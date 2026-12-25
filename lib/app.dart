import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import 'core/app_mode.dart';
import 'core/theme.dart';
import 'screens/favorites/favorites_screen.dart';
import 'screens/fixtures/fixtures_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/players/player_ranking_screen.dart';
import 'screens/standings/standings_screen.dart';
import 'core/i18n.dart';
import 'core/league.dart';
import 'widgets/bottom_menu.dart';
import 'widgets/screen_scale.dart';

class MatchUpApp extends StatelessWidget {
  const MatchUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 언어가 바뀌면 앱 전체를 새 언어로 다시 그린다 (열려 있던 상세 화면은 닫힘)
    return ValueListenableBuilder<AppLang>(
      valueListenable: I18n.lang,
      builder: (context, lang, _) => ValueListenableBuilder<Brightness>(
        valueListenable: AppMode.current,
        builder: (context, mode, _) => MaterialApp(
          key: ValueKey(lang),
          title: 'MatchUp',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.current,
          themeAnimationDuration: Duration.zero,
          scrollBehavior: const _DragScrollBehavior(),
          builder: (context, child) => _Repaint(
            mode: mode,
            child: ScreenScale(child: child!),
          ),
          home: const MainShell(),
        ),
      ),
    );
  }
}

/// 라이트/다크가 바뀌면 열려 있는 화면을 그대로 둔 채 모든 위젯을 새 색으로 다시 그린다
/// (AppColors 는 Theme 이 아니라 전역 값이라 저절로 다시 그려지지 않는다)
class _Repaint extends StatefulWidget {
  const _Repaint({required this.mode, required this.child});

  final Brightness mode;
  final Widget child;

  @override
  State<_Repaint> createState() => _RepaintState();
}

class _RepaintState extends State<_Repaint> {
  @override
  void didUpdateWidget(_Repaint old) {
    super.didUpdateWidget(old);
    if (old.mode == widget.mode) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void mark(Element e) {
        e.markNeedsBuild();
        e.visitChildren(mark);
      }

      (context as Element).visitChildren(mark);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 마우스로도 끌어서 넘길 수 있게 (기본은 터치만 가능)
class _DragScrollBehavior extends MaterialScrollBehavior {
  const _DragScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}

/// 하단 탭 인덱스. 다른 화면에서 탭을 바꿀 때 사용 (예: 홈의 "전체 보기")
final ValueNotifier<int> mainTab = ValueNotifier(0);

class MainTabs {
  MainTabs._();
  static const home = 0,
      fixtures = 1,
      standings = 2,
      players = 3,
      favorites = 4;
}

/// 하단 탭: 홈 / 일정 / 순위 / 선수 / 즐겨찾기
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: const _TabBody(),
    extendBody: true,
    bottomNavigationBar: ValueListenableBuilder<int>(
      valueListenable: mainTab,
      builder: (context, index, _) => BottomMenu(
        index: index,
        onSelect: (i) => mainTab.value = i,
        items: [
          (
            icon: Icons.home_outlined,
            selected: Icons.home_rounded,
            label: tr('홈', 'Home'),
          ),
          (
            icon: Icons.calendar_month_outlined,
            selected: Icons.calendar_month,
            label: tr('일정', 'Fixtures'),
          ),
          (
            icon: Icons.leaderboard_outlined,
            selected: Icons.leaderboard,
            label: tr('순위', 'Table'),
          ),
          (
            icon: Icons.person_outline_rounded,
            selected: Icons.person_rounded,
            label: tr('선수', 'Players'),
          ),
          (
            icon: Icons.star_outline_rounded,
            selected: Icons.star_rounded,
            label: tr('즐겨찾기', 'Favorites'),
          ),
        ],
      ),
    ),
  );
}

/// 탭 화면들. 탭을 바꿔도 각 화면 상태(스크롤, 불러온 데이터)가 유지된다.
/// 한꺼번에 만들면 화면이 멈추므로 처음 열 때 만들고, 만든 것은 그대로 다시 쓴다
class _TabBody extends StatefulWidget {
  const _TabBody();

  @override
  State<_TabBody> createState() => _TabBodyState();
}

class _TabBodyState extends State<_TabBody> {
  final _screens = <int, Widget>{};

  @override
  void initState() {
    super.initState();
    mainTab.addListener(_changed);
    LeagueState.current.addListener(_leagueChanged);
  }

  @override
  void dispose() {
    mainTab.removeListener(_changed);
    LeagueState.current.removeListener(_leagueChanged);
    super.dispose();
  }

  void _changed() => setState(() {});

  /// 리그를 바꾸면 보고 있는 화면은 새 리그로 다시 만들고, 나머지는 다음에 열 때 만든다
  void _leagueChanged() =>
      setState(() => _screens.removeWhere((i, _) => i != MainTabs.favorites));

  static Widget _create(int index) {
    // key 에 리그를 넣어서, 리그를 바꾸면 화면이 새 리그 데이터로 다시 만들어진다
    final code = LeagueState.current.value.code;
    return switch (index) {
      MainTabs.home => HomeScreen(key: ValueKey('home-$code')),
      MainTabs.fixtures => FixturesScreen(key: ValueKey('fixtures-$code')),
      MainTabs.standings => StandingsScreen(key: ValueKey('standings-$code')),
      MainTabs.players => PlayerRankingScreen(key: ValueKey('players-$code')),
      _ => const FavoritesScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final index = mainTab.value;
    _screens[index] ??= RepaintBoundary(child: _create(index));
    return IndexedStack(
      index: index,
      children: [
        for (var i = 0; i <= MainTabs.favorites; i++)
          _screens[i] ?? const SizedBox.shrink(),
      ],
    );
  }
}
