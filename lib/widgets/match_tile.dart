import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../models/match.dart';
import '../models/team.dart';
import '../screens/team/team_detail_screen.dart';
import 'team_crest.dart';

/// 경기 한 줄: 홈팀 | 스코어 or 시간 | 원정팀
class MatchTile extends StatelessWidget {
  const MatchTile(this.match, {super.key, this.showDate = false});

  final Match match;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final center = switch (match.status) {
      MatchStatus.finished ||
      MatchStatus.live => '${match.homeScore ?? 0} : ${match.awayScore ?? 0}',
      _ => formatMatchTime(match.utcDate),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        children: [
          if (showDate)
            Text(
              formatMatchDate(match.utcDate),
              style: theme.textTheme.labelSmall,
            ),
          Row(
            children: [
              Expanded(child: _TeamSide(match.homeTeam, alignEnd: true)),
              SizedBox(
                width: 80,
                child: Column(
                  children: [
                    Text(
                      center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (match.status == MatchStatus.live)
                      Text(
                        'LIVE',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.red,
                        ),
                      ),
                    if (match.status == MatchStatus.finished)
                      Text('종료', style: theme.textTheme.labelSmall),
                  ],
                ),
              ),
              Expanded(child: _TeamSide(match.awayTeam, alignEnd: false)),
            ],
          ),
        ],
      ),
    );
  }
}

class _TeamSide extends StatelessWidget {
  const _TeamSide(this.team, {required this.alignEnd});

  final Team team;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final name = Flexible(
      child: Text(
        team.shortName,
        overflow: TextOverflow.ellipsis,
        textAlign: alignEnd ? TextAlign.end : TextAlign.start,
      ),
    );
    final crest = TeamCrest(team, size: 24);
    return InkWell(
      onTap: () => TeamDetailScreen.open(context, team.id),
      child: Row(
        mainAxisAlignment: alignEnd
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: alignEnd
            ? [name, const SizedBox(width: 8), crest]
            : [crest, const SizedBox(width: 8), name],
      ),
    );
  }
}
