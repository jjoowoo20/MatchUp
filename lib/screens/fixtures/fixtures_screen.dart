import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../models/match.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/match_tile.dart';

/// 경기 일정: 주 단위로 이동하며 날짜별 경기 일정 및 스코어
class FixturesScreen extends StatefulWidget {
  const FixturesScreen({super.key});

  @override
  State<FixturesScreen> createState() => _FixturesScreenState();
}

class _FixturesScreenState extends State<FixturesScreen> {
  final _service = FootballService();
  late DateTime _weekStart;
  late Future<List<Match>> _future;

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DateTime.now());
    _weekStart = today.subtract(Duration(days: today.weekday - 1)); // 월요일
    _load();
  }

  DateTime get _weekEnd => _weekStart.add(const Duration(days: 6));

  void _load() => _future = _service.getMatches(from: _weekStart, to: _weekEnd);

  void _moveWeek(int delta) => setState(() {
    _weekStart = _weekStart.add(Duration(days: 7 * delta));
    _load();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('경기 일정')),
      body: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => _moveWeek(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Text(
                '${formatMatchDate(_weekStart)} ~ ${formatMatchDate(_weekEnd)}',
              ),
              IconButton(
                onPressed: () => _moveWeek(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const Divider(height: 1),
          Expanded(
            child: AsyncView<List<Match>>(
              future: _future,
              onRetry: () => setState(_load),
              builder: (context, matches) {
                if (matches.isEmpty) return const EmptyView('이번 주에는 경기가 없습니다.');
                final byDate = <DateTime, List<Match>>{};
                for (final m
                    in matches
                      ..sort((a, b) => a.utcDate.compareTo(b.utcDate))) {
                  byDate
                      .putIfAbsent(
                        DateUtils.dateOnly(m.utcDate.toLocal()),
                        () => [],
                      )
                      .add(m);
                }
                return ListView(
                  children: [
                    for (final entry in byDate.entries) ...[
                      Container(
                        width: double.infinity,
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        child: Text(formatMatchDate(entry.key)),
                      ),
                      for (final m in entry.value) MatchTile(m),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
