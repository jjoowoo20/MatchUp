import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/standing.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/team_crest.dart';
import '../team/team_detail_screen.dart';

/// 리그 순위표: 순위, 경기수, 승/무/패, 득실차, 승점 + 유럽대항전/강등권 표시
class StandingsScreen extends StatefulWidget {
  const StandingsScreen({super.key});

  @override
  State<StandingsScreen> createState() => _StandingsScreenState();
}

/// 순위 구역 (EPL 기준: 1~4 챔스, 5 유로파, 하위 3팀 강등)
Color? _zoneColor(int position, int total) {
  if (position <= 4) return AppColors.championsLeague;
  if (position == 5) return AppColors.europaLeague;
  if (total >= 10 && position > total - 3) return AppColors.relegation;
  return null;
}

class _StandingsScreenState extends State<StandingsScreen> {
  final _service = FootballService();
  late Future<List<Standing>> _future = _service.getStandings();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('리그 순위')),
      body: AsyncView<List<Standing>>(
        future: _future,
        onRetry: () => setState(() => _future = _service.getStandings()),
        builder: (context, rows) => RefreshIndicator(
          onRefresh: () async {
            setState(() => _future = _service.getStandings());
            await _future;
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Card(
                child: Column(
                  children: [
                    const _Row.header(),
                    for (final s in rows) ...[
                      const Divider(),
                      InkWell(
                        onTap: () => TeamDetailScreen.open(context, s.team.id),
                        child: _Row(
                          s,
                          zone: _zoneColor(s.position, rows.length),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _Legend(AppColors.championsLeague, '챔피언스리그'),
                  _Legend(AppColors.europaLeague, '유로파리그'),
                  _Legend(AppColors.relegation, '강등'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(Standing this.s, {this.zone});
  const _Row.header() : s = null, zone = null;

  final Standing? s;
  final Color? zone;

  @override
  Widget build(BuildContext context) {
    final s = this.s;
    final header = s == null;
    final base = TextStyle(
      fontSize: header ? 12 : 14,
      color: header ? AppColors.muted : AppColors.ink,
      fontWeight: header ? FontWeight.w600 : FontWeight.w400,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    Widget num(String t, {double w = 30, TextStyle? style}) => SizedBox(
      width: w,
      child: Text(t, textAlign: TextAlign.center, style: style ?? base),
    );

    return Padding(
      padding: EdgeInsets.symmetric(vertical: header ? 12 : 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 24,
            decoration: BoxDecoration(
              color: zone,
              borderRadius: const BorderRadius.horizontal(
                right: Radius.circular(4),
              ),
            ),
          ),
          num(
            header ? '#' : '${s.position}',
            w: 30,
            style: base.copyWith(fontWeight: header ? null : FontWeight.w700),
          ),
          if (!header) ...[
            TeamCrest(s.team, size: 22),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              header ? '팀' : s.team.shortName,
              overflow: TextOverflow.ellipsis,
              style: base.copyWith(fontWeight: header ? null : FontWeight.w600),
            ),
          ),
          num(header ? '경기' : '${s.playedGames}'),
          num(header ? '승' : '${s.won}', w: 26),
          num(header ? '무' : '${s.draw}', w: 26),
          num(header ? '패' : '${s.lost}', w: 26),
          num(
            header
                ? '득실'
                : '${s.goalDifference > 0 ? '+' : ''}${s.goalDifference}',
            w: 36,
          ),
          num(
            header ? '승점' : '${s.points}',
            w: 40,
            style: header
                ? base
                : base.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.purple,
                  ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label);
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
    ],
  );
}
