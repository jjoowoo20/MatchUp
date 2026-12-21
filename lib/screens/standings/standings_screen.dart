import 'package:flutter/material.dart';

import '../../models/standing.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/team_crest.dart';
import '../team/team_detail_screen.dart';

/// 리그 순위표: 순위, 경기수, 승/무/패, 득실차, 승점
class StandingsScreen extends StatefulWidget {
  const StandingsScreen({super.key});

  @override
  State<StandingsScreen> createState() => _StandingsScreenState();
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
        builder: (context, rows) => ListView(
          children: [
            const _Row(
              cells: ['#', '팀', '경기', '승', '무', '패', '득실', '승점'],
              header: true,
            ),
            for (final s in rows)
              InkWell(
                onTap: () => TeamDetailScreen.open(context, s.team.id),
                child: _Row(
                  team: s,
                  cells: [
                    '${s.position}',
                    s.team.shortName,
                    '${s.playedGames}',
                    '${s.won}',
                    '${s.draw}',
                    '${s.lost}',
                    '${s.goalDifference > 0 ? '+' : ''}${s.goalDifference}',
                    '${s.points}',
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.cells, this.header = false, this.team});

  final List<String> cells;
  final bool header;
  final Standing? team;

  @override
  Widget build(BuildContext context) {
    final style = header
        ? Theme.of(context).textTheme.labelMedium
        : Theme.of(context).textTheme.bodyMedium;
    Widget cell(String text, {int flex = 1, bool bold = false}) => Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: bold ? style?.copyWith(fontWeight: FontWeight.bold) : style,
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          cell(cells[0]),
          Expanded(
            flex: 4,
            child: Row(
              children: [
                if (team != null) ...[
                  TeamCrest(team!.team, size: 20),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    cells[1],
                    style: style,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          for (final c in cells.sublist(2, 7)) cell(c),
          cell(cells[7], bold: true),
        ],
      ),
    );
  }
}
