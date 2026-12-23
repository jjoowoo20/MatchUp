import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/labels.dart';
import '../../core/app_mode.dart';
import '../../core/theme.dart';
import '../../models/match.dart';
import '../../models/player.dart';
import '../../models/standing.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/game_ui.dart';
import '../../widgets/glow.dart';
import '../../widgets/match_tile.dart';
import '../../widgets/section.dart';
import '../../widgets/team_crest.dart';
import '../player/player_detail_screen.dart';
import '../players/player_search_screen.dart';
import '../team/team_detail_screen.dart';
import '../../core/i18n.dart';
import '../../widgets/league_tabs.dart';

/// 홈: 주요 경기(진행 중 or 다음 경기) / 다가오는 경기 / 득점 TOP / 최근 결과 / 순위 TOP 5
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = FootballService();
  late Future<List<Match>> _matches;
  late Future<List<Standing>> _standings;
  late Future<List<PlayerStat>> _scorers;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final now = DateTime.now();
    _matches = _loadMatches(now);
    // 경기 목록이 실패하면 아래 섹션이 그려지지 않아 에러를 받을 곳이 없음 → 미리 처리됨으로 표시
    _standings = _service.getStandings()..ignore();
    _scorers = _service.getScorers(limit: 10)..ignore();
  }

  Future<List<Match>> _loadMatches(DateTime now) async {
    final list = await _service.getMatches(
      // 챔피언스리그는 경기 간격이 길어서 넉넉하게 받는다
      from: now.subtract(const Duration(days: 21)),
      to: now.add(const Duration(days: 35)),
    );
    if (list.any((m) => m.status == MatchStatus.finished)) return list;
    // 시즌이 끝나 최근 경기가 없으면 지난 시즌의 마지막 경기들
    final last = await _service.getMatches(
      from: now.subtract(const Duration(days: 150)),
      to: now,
    );
    return [...last, ...list];
  }

  Future<void> _refresh() async {
    setState(_load);
    // 에러는 각 섹션이 화면에 보여주므로 여기서는 끝나기만 기다림
    try {
      await Future.wait([_matches, _standings, _scorers]);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Match>>(
          future: _matches,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return ListView(
                children: const [
                  _HomeHeader(),
                  SizedBox(height: 80),
                  Center(child: CircularProgressIndicator()),
                ],
              );
            }
            if (snap.hasError) {
              return ListView(
                children: [
                  const _HomeHeader(),
                  MessageView(
                    icon: Icons.wifi_off_rounded,
                    title: tr('불러오지 못했어요', 'Couldn\'t load'),
                    message: '${snap.error}',
                    actionLabel: tr('다시 시도', 'Retry'),
                    onAction: () => setState(_load),
                  ),
                ],
              );
            }
            final matches = snap.data!;
            final live = matches
                .where((m) => m.status == MatchStatus.live)
                .toList();
            final recent =
                matches.where((m) => m.status == MatchStatus.finished).toList()
                  ..sort((a, b) => b.utcDate.compareTo(a.utcDate));
            final upcoming =
                matches.where((m) => m.status == MatchStatus.scheduled).toList()
                  ..sort((a, b) => a.utcDate.compareTo(b.utcDate));
            final featured = live.isNotEmpty
                ? live.first
                : upcoming.firstOrNull ?? recent.firstOrNull; // 시즌이 끝났으면 마지막 경기

            return ListView(
              padding: EdgeInsets.only(bottom: bottomSpace(context)),
              children: [
                _HomeHeader(featured: featured),
                if (live.length > 1) ...[
                  SectionHeader(tr('진행 중', 'Live now')),
                  MatchGrid(live.skip(1).toList()),
                ],
                if (upcoming.isNotEmpty) ...[
                  SectionHeader(
                    tr('다가오는 경기', 'Upcoming'),
                    actionLabel: tr('일정', 'Fixtures'),
                    onAction: () => mainTab.value = MainTabs.fixtures,
                  ),
                  SizedBox(
                    height: 214,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: upcoming.length.clamp(0, 10),
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) => MatchCard(upcoming[i], width: 300),
                    ),
                  ),
                ],
                SectionHeader(
                  tr('득점 TOP', 'Top scorers'),
                  actionLabel: tr('랭킹', 'Rankings'),
                  onAction: () => mainTab.value = MainTabs.players,
                ),
                AsyncView<List<PlayerStat>>(
                  future: _scorers,
                  compact: true,
                  builder: (context, stats) => stats.isEmpty
                      ? CardList(
                          children: [
                            EmptyView(
                              tr(
                                '득점 기록은 football-data.org API 키를 넣으면 볼 수 있어요',
                                'Scorer stats need a football-data.org API key',
                              ),
                            ),
                          ],
                        )
                      : SizedBox(
                          height: 140 * 1.42,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: stats.length.clamp(0, 10),
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, i) {
                              final s = stats[i];
                              return PlayerCard(
                                width: 140,
                                name: s.player.name,
                                displayName: s.player.displayName,
                                position: positionLabel(s.player.position),
                                team: s.team,
                                dateOfBirth: s.player.dateOfBirth,
                                headline: '${s.goals}',
                                headlineLabel: 'GOALS',
                                tier: tierForRank(i + 1),
                                badge: RankBadge(i + 1),
                                stats: [
                                  ('APP', '${s.playedMatches}'),
                                  ('GL', '${s.goals}'),
                                  ('AST', '${s.assists}'),
                                ],
                                onTap: () => PlayerDetailScreen.open(
                                  context,
                                  s.player.id,
                                ),
                              );
                            },
                          ),
                        ),
                ),
                SectionHeader(tr('최근 결과', 'Latest results')),
                if (recent.isEmpty)
                  CardList(
                    children: [
                      EmptyView(tr('최근 경기가 없습니다', 'No recent matches')),
                    ],
                  )
                else
                  MatchGrid(recent.take(6).toList()),
                SectionHeader(
                  tr('순위', 'Table'),
                  actionLabel: tr('전체 순위', 'Full table'),
                  onAction: () => mainTab.value = MainTabs.standings,
                ),
                AsyncView<List<Standing>>(
                  future: _standings,
                  compact: true,
                  builder: (context, rows) =>
                      _MiniStandings(rows.take(5).toList()),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 상단 히어로: 로고 + 주요 경기
class _HomeHeader extends StatelessWidget {
  const _HomeHeader({this.featured});

  final Match? featured;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final f = featured;
    return Glow(
      child: Padding(
        padding: EdgeInsets.only(top: top + 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: AppMode.isDark
                            ? const [Color(0xFF6BE0A8), Color(0xFF2C9BD6)]
                            : const [Color(0xFF17A67C), Color(0xFF0B74B8)],
                      ),
                    ),
                    child: Icon(
                      Icons.sports_soccer,
                      color: AppColors.onAccent,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 10),
                  // 좁은 휴대폰에서는 버튼 자리를 남기고 글자를 줄인다
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('MatchUp', style: AppText.hud(24)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const PlayerSearchButton(),
                  const SizedBox(width: 8),
                  const TopActions(),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const LeagueCircles(),
            if (f != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: MatchCard(f, large: true),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniStandings extends StatelessWidget {
  const _MiniStandings(this.rows);
  final List<Standing> rows;

  @override
  Widget build(BuildContext context) {
    final head = AppText.caps;
    return CardList(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              SizedBox(width: 30, child: Text('#', style: head)),
              Expanded(child: Text('TEAM', style: head)),
              SizedBox(
                width: 40,
                child: Text('P', style: head, textAlign: TextAlign.center),
              ),
              SizedBox(
                width: 44,
                child: Text('GD', style: head, textAlign: TextAlign.center),
              ),
              SizedBox(
                width: 40,
                child: Text('PTS', style: head, textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
        for (final s in rows)
          InkWell(
            onTap: () => TeamDetailScreen.open(context, s.team.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Row(
                children: [
                  SizedBox(
                    width: 30,
                    child: Text(
                      '${s.position}',
                      style: AppText.hud(
                        16,
                        color: s.position <= 4
                            ? AppColors.accent
                            : AppColors.muted,
                      ),
                    ),
                  ),
                  TeamCrest(s.team, size: 26),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.team.shortName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${s.playedGames}',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${s.goalDifference > 0 ? '+' : ''}${s.goalDifference}',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${s.points}',
                      textAlign: TextAlign.center,
                      style: AppText.hud(17, color: AppColors.accent),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
