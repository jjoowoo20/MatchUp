import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'screens/favorites/favorites_screen.dart';
import 'screens/fixtures/fixtures_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/players/player_ranking_screen.dart';
import 'screens/standings/standings_screen.dart';
import 'core/i18n.dart';
import 'widgets/screen_scale.dart';

class MatchUpApp extends StatelessWidget {
  const MatchUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 언어가 바뀌면 앱 전체를 새 언어로 다시 그린다 (열려 있던 상세 화면은 닫힘)
    return ValueListenableBuilder<AppLang>(
      valueListenable: I18n.lang,
      builder: (context, lang, _) => MaterialApp(
        key: ValueKey(lang),
        title: 'MatchUp',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        builder: (context, child) => ScreenScale(child: child!),
        home: const MainShell(),
      ),
    );
  }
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

  static const _screens = [
    HomeScreen(),
    FixturesScreen(),
    StandingsScreen(),
    PlayerRankingScreen(),
    FavoritesScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: mainTab,
      builder: (context, index, _) => Scaffold(
        // IndexedStack: 탭을 바꿔도 각 화면 상태(스크롤, 불러온 데이터)가 유지됨
        body: IndexedStack(index: index, children: _screens),
        bottomNavigationBar: DecoratedBox(
          // 탭바 위쪽 네온 라인
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (i) => mainTab.value = i,
            destinations: [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: tr('홈', 'Home'),
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: tr('일정', 'Fixtures'),
              ),
              NavigationDestination(
                icon: Icon(Icons.leaderboard_outlined),
                selectedIcon: Icon(Icons.leaderboard),
                label: tr('순위', 'Table'),
              ),
              NavigationDestination(
                icon: Icon(Icons.emoji_events_outlined),
                selectedIcon: Icon(Icons.emoji_events),
                label: tr('선수', 'Players'),
              ),
              NavigationDestination(
                icon: Icon(Icons.star_outline_rounded),
                selectedIcon: Icon(Icons.star_rounded),
                label: tr('즐겨찾기', 'Favorites'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
