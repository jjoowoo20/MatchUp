import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/player.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/section.dart';
import '../../widgets/team_crest.dart';
import '../player/player_detail_screen.dart';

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
        appBar: AppBar(
          title: const Text('선수 랭킹'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '득점'),
              Tab(text: '도움'),
            ],
          ),
        ),
        body: AsyncView<List<PlayerStat>>(
          future: _future,
          onRetry: () =>
              setState(() => _future = _service.getScorers(limit: 30)),
          builder: (context, stats) => TabBarView(
            children: [
              _RankingList(stats: stats, value: (s) => s.goals, unit: '골'),
              _RankingList(stats: stats, value: (s) => s.assists, unit: '도움'),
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
    if (sorted.isEmpty) return const EmptyView('기록이 없습니다');
    final podium = sorted.take(3).toList();
    final rest = sorted.skip(3).toList();

    return ListView(
      padding: const EdgeInsets.only(top: 16, bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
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
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 16),
          CardList(
            children: [
              for (var i = 0; i < rest.length; i++)
                _RankTile(
                  rank: i + 4,
                  stat: rest[i],
                  value: value(rest[i]),
                  unit: unit,
                ),
            ],
          ),
        ],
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
    final first = rank == 1;
    final medal = [
      const Color(0xFFFFC107),
      const Color(0xFFB0BEC5),
      const Color(0xFFCD7F32),
    ][rank - 1];
    return GestureDetector(
      onTap: () => PlayerDetailScreen.open(context, stat.player.id),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: EdgeInsets.fromLTRB(8, first ? 20 : 14, 8, 14),
        decoration: BoxDecoration(
          gradient: first ? AppColors.headerGradient : null,
          color: first ? null : Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                InitialAvatar(
                  name: stat.player.name,
                  colorSeed: stat.team.id,
                  size: first ? 64 : 52,
                ),
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: CircleAvatar(
                    radius: 11,
                    backgroundColor: medal,
                    child: Text(
                      '$rank',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              stat.player.name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: first ? Colors.white : AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TeamCrest(stat.team, size: 14),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    stat.team.shortName,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: first ? Colors.white70 : AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '$value',
              style: TextStyle(
                fontSize: first ? 30 : 24,
                fontWeight: FontWeight.w900,
                color: first ? AppColors.accent : AppColors.purple,
              ),
            ),
            Text(
              unit,
              style: TextStyle(
                fontSize: 11,
                color: first ? Colors.white70 : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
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
    return ListTile(
      onTap: () => PlayerDetailScreen.open(context, stat.player.id),
      leading: SizedBox(
        width: 72,
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: Text(
                '$rank',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
            ),
            InitialAvatar(
              name: stat.player.name,
              colorSeed: stat.team.id,
              size: 40,
            ),
          ],
        ),
      ),
      title: Text(
        stat.player.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Row(
        children: [
          TeamCrest(stat.team, size: 14),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${stat.team.shortName} · ${stat.playedMatches}경기',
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
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.purple,
              ),
            ),
            TextSpan(
              text: ' $unit',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
