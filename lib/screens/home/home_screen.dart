import 'package:flutter/material.dart';

import '../../models/match.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/match_tile.dart';

/// 홈: 진행 중 / 최근 결과 / 다가오는 경기 / 리그 소식
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = FootballService();
  late Future<List<Match>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final now = DateTime.now();
    _future = _service.getMatches(
      from: now.subtract(const Duration(days: 7)),
      to: now.add(const Duration(days: 7)),
    );
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MatchUp')),
      body: AsyncView<List<Match>>(
        future: _future,
        onRetry: () => setState(_load),
        builder: (context, matches) {
          final live = matches
              .where((m) => m.status == MatchStatus.live)
              .toList();
          final recent =
              matches.where((m) => m.status == MatchStatus.finished).toList()
                ..sort((a, b) => b.utcDate.compareTo(a.utcDate));
          final upcoming =
              matches.where((m) => m.status == MatchStatus.scheduled).toList()
                ..sort((a, b) => a.utcDate.compareTo(b.utcDate));

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              children: [
                if (live.isNotEmpty) _Section(title: '진행 중', matches: live),
                _Section(title: '최근 경기 결과', matches: recent.take(5).toList()),
                _Section(title: '다가오는 경기', matches: upcoming.take(5).toList()),
                const _NewsSection(),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.matches});

  final String title;
  final List<Match> matches;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          if (matches.isEmpty)
            const Padding(padding: EdgeInsets.all(16), child: Text('경기가 없습니다.'))
          else
            for (final m in matches) MatchTile(m, showDate: true),
        ],
      ),
    );
  }
}

class _NewsSection extends StatelessWidget {
  const _NewsSection();

  @override
  Widget build(BuildContext context) {
    // TODO: 리그 소식 - 축구 데이터 API에는 뉴스가 없는 경우가 많아서 별도 소스(RSS 등) 필요
    return Card(
      margin: const EdgeInsets.all(12),
      child: const ListTile(
        leading: Icon(Icons.newspaper),
        title: Text('리그 소식'),
        subtitle: Text('준비 중'),
      ),
    );
  }
}
