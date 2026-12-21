import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/match.dart';
import '../../models/standing.dart';
import '../../models/team.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/match_tile.dart';
import '../../widgets/section.dart';
import '../../widgets/team_crest.dart';
import '../team/team_detail_screen.dart';

/// 홈: 주요 경기(진행 중 or 다음 경기) / 다가오는 경기 / 최근 결과 / 순위 TOP 5
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = FootballService();
  late Future<List<Match>> _matches;
  late Future<List<Standing>> _standings;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final now = DateTime.now();
    _matches = _service.getMatches(
      from: now.subtract(const Duration(days: 7)),
      to: now.add(const Duration(days: 7)),
    );
    // 경기 목록이 실패하면 순위 섹션이 그려지지 않아 에러를 받을 곳이 없음 → 미리 처리됨으로 표시
    _standings = _service.getStandings()..ignore();
  }

  Future<void> _refresh() async {
    setState(_load);
    // 에러는 각 섹션이 화면에 보여주므로 여기서는 끝나기만 기다림
    try {
      await Future.wait([_matches, _standings]);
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
                    title: '불러오지 못했어요',
                    message: '${snap.error}',
                    actionLabel: '다시 시도',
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
                : (upcoming.isNotEmpty ? upcoming.first : null);

            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _HomeHeader(featured: featured),
                if (live.length > 1) ...[
                  const SectionHeader('진행 중'),
                  CardList(
                    children: [for (final m in live.skip(1)) MatchTile(m)],
                  ),
                ],
                SectionHeader(
                  '다가오는 경기',
                  actionLabel: '일정',
                  onAction: () => mainTab.value = MainTabs.fixtures,
                ),
                if (upcoming.isEmpty)
                  const CardList(children: [EmptyView('예정된 경기가 없습니다')])
                else
                  SizedBox(
                    height: 168,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: upcoming.length.clamp(0, 10),
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) => MatchCard(upcoming[i]),
                    ),
                  ),
                const SectionHeader('최근 결과'),
                if (recent.isEmpty)
                  const CardList(children: [EmptyView('최근 경기가 없습니다')])
                else
                  CardList(
                    children: [
                      for (final m in recent.take(5))
                        MatchTile(m, showDate: true),
                    ],
                  ),
                SectionHeader(
                  '순위',
                  actionLabel: '전체 순위',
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

/// 상단 보라 헤더 + 주요 경기
class _HomeHeader extends StatelessWidget {
  const _HomeHeader({this.featured});

  final Match? featured;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final f = featured;
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, top + 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.sports_soccer,
                color: AppColors.accent,
                size: 26,
              ),
              const SizedBox(width: 8),
              const Text(
                'MatchUp',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const Spacer(),
              Text(
                formatMatchDate(DateTime.now()),
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Premier League',
            style: TextStyle(color: Colors.white60, fontSize: 13),
          ),
          if (f != null) ...[const SizedBox(height: 20), _FeaturedMatch(f)],
        ],
      ),
    );
  }
}

class _FeaturedMatch extends StatelessWidget {
  const _FeaturedMatch(this.match);
  final Match match;

  @override
  Widget build(BuildContext context) {
    final isLive = match.status == MatchStatus.live;
    Widget team(Team t) => Expanded(
      child: InkWell(
        onTap: () => TeamDetailScreen.open(context, t.id),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: TeamCrest(t, size: 44),
            ),
            const SizedBox(height: 8),
            Text(
              t.shortName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          Text(
            isLive ? '지금 진행 중' : '다음 경기',
            style: TextStyle(
              color: isLive ? AppColors.accent : Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              team(match.homeTeam),
              Column(
                children: [
                  Text(
                    isLive
                        ? '${match.homeScore ?? 0} - ${match.awayScore ?? 0}'
                        : formatMatchTime(match.utcDate),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  isLive
                      ? MatchStatusBadge(match, onDark: true)
                      : Text(
                          formatMatchDate(match.utcDate),
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                ],
              ),
              team(match.awayTeam),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStandings extends StatelessWidget {
  const _MiniStandings(this.rows);
  final List<Standing> rows;

  @override
  Widget build(BuildContext context) {
    const head = TextStyle(
      color: AppColors.muted,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    );
    return CardList(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              SizedBox(width: 28, child: Text('#', style: head)),
              Expanded(child: Text('팀', style: head)),
              SizedBox(
                width: 40,
                child: Text('경기', style: head, textAlign: TextAlign.center),
              ),
              SizedBox(
                width: 44,
                child: Text('득실', style: head, textAlign: TextAlign.center),
              ),
              SizedBox(
                width: 40,
                child: Text('승점', style: head, textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
        for (final s in rows)
          InkWell(
            onTap: () => TeamDetailScreen.open(context, s.team.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${s.position}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TeamCrest(s.team, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.team.shortName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${s.playedGames}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${s.goalDifference > 0 ? '+' : ''}${s.goalDifference}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${s.points}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.purple,
                      ),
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
