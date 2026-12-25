import 'package:flutter/material.dart';

import '../../core/labels.dart';
import '../../core/theme.dart';
import '../../models/player.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/game_ui.dart';
import '../../widgets/section.dart';
import '../../widgets/team_crest.dart';
import '../player/player_detail_screen.dart';
import '../../core/i18n.dart';
import '../../widgets/glow.dart';
import '../../widgets/league_tabs.dart';
import 'player_search_screen.dart';

/// 선수 랭킹: 득점왕 / 도움왕 (TOP 3 시상대 + 나머지 목록)
class PlayerRankingScreen extends StatefulWidget {
  const PlayerRankingScreen({super.key});

  @override
  State<PlayerRankingScreen> createState() => _PlayerRankingScreenState();
}

class _PlayerRankingScreenState extends State<PlayerRankingScreen> {
  final _service = FootballService();
  late Future<List<PlayerStat>> _future = _service.getScorers(limit: 30);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: glowAppBar(
          title: tr('선수 랭킹', 'Player rankings'),
          actions: const [PlayerSearchButton(), SizedBox(width: 8)],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(
              const LeagueTabs().preferredSize.height + kTextTabBarHeight,
            ),
            child: Column(
              children: [
                const LeagueTabs(),
                Container(
                  height: kTextTabBarHeight,
                  constraints: const BoxConstraints(maxWidth: 420),
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(4),
                  decoration: ShapeDecoration(
                    color: AppColors.panelHigh,
                    shape: pill(),
                  ),
                  child: TabBar(
                    tabs: [
                      Tab(text: tr('득점', 'Goals')),
                      Tab(text: tr('도움', 'Assists')),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        body: AsyncView<List<PlayerStat>>(
          future: _future,
          onRetry: () =>
              setState(() => _future = _service.getScorers(limit: 30)),
          builder: (context, stats) => TabBarView(
            children: [
              _RankingList(
                stats: stats,
                value: (s) => s.goals,
                unit: tr('골', 'goals'),
              ),
              _RankingList(
                stats: stats,
                value: (s) => s.assists,
                unit: tr('도움', 'assists'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RankingList extends StatelessWidget {
  const _RankingList({
    required this.stats,
    required this.value,
    required this.unit,
  });

  final List<PlayerStat> stats;
  final int Function(PlayerStat) value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    // 참고: 도움 순위는 "득점 상위 N명" 안에서 정렬한 것. 정확한 도움왕은 API 지원 여부 확인 필요.
    final sorted = [...stats]..sort((a, b) => value(b).compareTo(value(a)));
    if (sorted.isEmpty) {
      return EmptyView(
        tr(
          '득점 기록은 football-data.org API 키를 넣으면 볼 수 있어요',
          'Scorer stats need a football-data.org API key',
        ),
      );
    }
    final podium = sorted.take(3).toList();
    final rest = sorted.skip(3).toList();

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          // 넓은 화면에서 카드가 화면보다 길어지지 않게 폭 제한
          sliver: SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // 2위 - 1위 - 3위 순으로 배치
                    for (final i in [1, 0, 2])
                      if (i < podium.length)
                        Expanded(
                          child: _PodiumCard(
                            rank: i + 1,
                            stat: podium[i],
                            value: value(podium[i]),
                            unit: unit,
                          ),
                        )
                      else
                        const Expanded(child: SizedBox()),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (rest.isNotEmpty)
          SliverCardList(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            itemCount: rest.length,
            itemBuilder: (_, i) => _RankTile(
              rank: i + 4,
              stat: rest[i],
              value: value(rest[i]),
              unit: unit,
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: bottomSpace(context))),
      ],
    );
  }
}

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({
    required this.rank,
    required this.stat,
    required this.value,
    required this.unit,
  });

  final int rank;
  final PlayerStat stat;
  final int value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        // 1위 카드는 크게, 2·3위는 조금 작게
        final width = (c.maxWidth - 8) * (rank == 1 ? 1.0 : 0.9);
        return Center(
          child: PlayerCard(
            width: width,
            name: stat.player.name,
            displayName: stat.player.displayName,
            position: positionLabel(stat.player.position),
            team: stat.team,
            dateOfBirth: stat.player.dateOfBirth,
            headline: '$value',
            headlineLabel: unit == tr('골', 'goals') ? 'GOALS' : 'ASSISTS',
            tier: tierForRank(rank),
            badge: RankBadge(rank),
            stats: [
              ('APP', '${stat.playedMatches}'),
              ('GL', '${stat.goals}'),
              ('AST', '${stat.assists}'),
            ],
            onTap: () => PlayerDetailScreen.open(context, stat.player.id),
          ),
        );
      },
    );
  }
}

class _RankTile extends StatelessWidget {
  const _RankTile({
    required this.rank,
    required this.stat,
    required this.value,
    required this.unit,
  });

  final int rank;
  final PlayerStat stat;
  final int value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final pos = positionLabel(stat.player.position);
    return ListTile(
      onTap: () => PlayerDetailScreen.open(context, stat.player.id),
      leading: SizedBox(
        width: 82,
        child: Row(
          children: [
            SizedBox(
              width: 30,
              child: Text(
                '$rank',
                style: AppText.hud(17, color: AppColors.muted),
              ),
            ),
            InitialAvatar(
              name: stat.player.name,
              colorSeed: stat.team.id,
              dateOfBirth: stat.player.dateOfBirth,
              size: 46,
            ),
          ],
        ),
      ),
      title: Text(
        stat.player.displayName,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Row(
        children: [
          Text(
            pos,
            style: AppText.hud(
              12,
              color: AppColors.position(pos),
              weight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 8),
          TeamCrest(stat.team, size: 16),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              tr(
                '${stat.team.shortName} · ${stat.playedMatches}경기',
                '${stat.team.shortName} · ${stat.playedMatches} apps',
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      trailing: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$value',
              style: AppText.hud(22, color: AppColors.accent),
            ),
            TextSpan(
              text: ' $unit',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
