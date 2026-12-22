import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/match.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/match_tile.dart';
import '../../widgets/section.dart';
import '../../core/i18n.dart';
import '../../widgets/glow.dart';
import '../../widgets/league_tabs.dart';

/// 경기 일정: 주 단위로 이동하며 날짜별 경기 일정 및 스코어
class FixturesScreen extends StatefulWidget {
  const FixturesScreen({super.key});

  @override
  State<FixturesScreen> createState() => _FixturesScreenState();
}

class _FixturesScreenState extends State<FixturesScreen> {
  final _service = FootballService();
  late final DateTime _thisWeek;
  late DateTime _weekStart;
  late Future<List<Match>> _future;

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DateTime.now());
    _thisWeek = today.subtract(Duration(days: today.weekday - 1)); // 월요일
    _weekStart = _thisWeek;
    _load();
  }

  DateTime get _weekEnd => _weekStart.add(const Duration(days: 6));

  void _load() => _future = _service.getMatches(from: _weekStart, to: _weekEnd);

  void _setWeek(DateTime start) => setState(() {
    _weekStart = start;
    _load();
  });

  /// 보고 있는 주의 다음(또는 이전)에 있는 가장 가까운 경기 주로 이동
  Future<void> _goToMatch({required bool next}) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final found = await _service.getMatches(
        from: next
            ? _weekEnd.add(const Duration(days: 1))
            : _weekStart.subtract(const Duration(days: 150)),
        to: next
            ? _weekEnd.add(const Duration(days: 90))
            : _weekStart.subtract(const Duration(days: 1)),
      );
      if (!mounted) return;
      if (found.isEmpty) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              next
                  ? tr('예정된 경기가 없습니다', 'No upcoming matches')
                  : tr('지난 경기가 없습니다', 'No earlier matches'),
            ),
          ),
        );
        return;
      }
      final day = found
          .map((m) => DateUtils.dateOnly(m.utcDate.toLocal()))
          .reduce((a, b) => a.isBefore(b) == next ? a : b);
      _setWeek(DateTime(day.year, day.month, day.day - day.weekday + 1));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isThisWeek = _weekStart == _thisWeek;
    return Scaffold(
      appBar: glowAppBar(
        title: tr('경기 일정', 'Fixtures'),
        actions: [
          if (!isThisWeek)
            TextButton(
              onPressed: () => _setWeek(_thisWeek),
              child: Text(tr('이번 주', 'This week')),
            ),
        ],
        bottom: const LeagueTabs(),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => _setWeek(
                        _weekStart.subtract(const Duration(days: 7)),
                      ),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            isThisWeek
                                ? tr('이번 주', 'This week')
                                : tr(
                                    '${_weekStart.year}년',
                                    '${_weekStart.year}',
                                  ),
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            '${formatMatchDate(_weekStart)} ~ ${formatMatchDate(_weekEnd)}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          _setWeek(_weekStart.add(const Duration(days: 7))),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: AsyncView<List<Match>>(
              future: _future,
              onRetry: () => setState(_load),
              builder: (context, matches) {
                if (matches.isEmpty) {
                  return SingleChildScrollView(
                    padding: EdgeInsets.only(bottom: bottomSpace(context)),
                    child: Column(
                      children: [
                        MessageView(
                          icon: Icons.event_busy,
                          title: tr('이 주에는 경기가 없습니다', 'No matches this week'),
                          actionLabel: tr('다음 경기 보기', 'Go to next match'),
                          onAction: () => _goToMatch(next: true),
                        ),
                        TextButton(
                          onPressed: () => _goToMatch(next: false),
                          child: Text(tr('지난 경기 보기', 'Go to last match')),
                        ),
                      ],
                    ),
                  );
                }
                final byDate = <DateTime, List<Match>>{};
                for (final m in [
                  ...matches,
                ]..sort((a, b) => a.utcDate.compareTo(b.utcDate))) {
                  byDate
                      .putIfAbsent(
                        DateUtils.dateOnly(m.utcDate.toLocal()),
                        () => [],
                      )
                      .add(m);
                }
                final today = DateUtils.dateOnly(DateTime.now());
                return ListView(
                  padding: EdgeInsets.only(bottom: bottomSpace(context)),
                  children: [
                    for (final entry in byDate.entries) ...[
                      SectionHeader(
                        entry.key == today
                            ? tr(
                                '오늘 · ${formatMatchDate(entry.key)}',
                                'Today · ${formatMatchDate(entry.key)}',
                              )
                            : formatMatchDate(entry.key),
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                      ),
                      MatchGrid(entry.value),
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
