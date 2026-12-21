import 'package:flutter/material.dart';

import '../../models/player.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/team_crest.dart';
import '../player/player_detail_screen.dart';

/// 선수 랭킹: 득점왕 / 도움왕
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
    if (sorted.isEmpty) return const EmptyView('기록이 없습니다.');
    return ListView.separated(
      itemCount: sorted.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final s = sorted[i];
        return ListTile(
          onTap: () => PlayerDetailScreen.open(context, s.player.id),
          leading: SizedBox(width: 28, child: Center(child: Text('${i + 1}'))),
          title: Text(s.player.name),
          subtitle: Row(
            children: [
              TeamCrest(s.team, size: 16),
              const SizedBox(width: 6),
              Text('${s.team.shortName} · ${s.playedMatches}경기'),
            ],
          ),
          trailing: Text(
            '${value(s)} $unit',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        );
      },
    );
  }
}
