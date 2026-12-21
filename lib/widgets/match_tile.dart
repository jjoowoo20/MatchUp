import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/match.dart';
import '../models/team.dart';
import '../screens/team/team_detail_screen.dart';
import 'team_crest.dart';
import '../core/i18n.dart';

/// 경기 상태 뱃지: LIVE / 종료 / 시작 시간
class MatchStatusBadge extends StatelessWidget {
  const MatchStatusBadge(this.match, {super.key, this.onDark = false});

  final Match match;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (match.status) {
      MatchStatus.live => ('LIVE', Colors.white, AppColors.live),
      MatchStatus.finished => ('FT', AppColors.muted, AppColors.panelHigh),
      _ => (
        formatMatchTime(match.utcDate),
        AppColors.accent,
        AppColors.accent.withValues(alpha: 0.12),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: ShapeDecoration(
        color: bg,
        shape: gameShape(cut: 5, side: BorderSide.none),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (match.status == MatchStatus.live) ...[
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// 경기 한 줄: 홈팀 | 스코어 or 시간 | 원정팀
class MatchTile extends StatelessWidget {
  const MatchTile(this.match, {super.key, this.showDate = false});

  final Match match;
  final bool showDate;

  bool get _hasScore =>
      match.status == MatchStatus.finished || match.status == MatchStatus.live;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final h = match.homeScore ?? 0, a = match.awayScore ?? 0;
    final finished = match.status == MatchStatus.finished;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        children: [
          if (showDate)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${formatMatchDate(match.utcDate)}${match.matchday != null ? tr(' · ${match.matchday}라운드', ' · MD ${match.matchday}') : ''}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: _TeamSide(
                  match.homeTeam,
                  alignEnd: true,
                  dim: finished && h < a,
                ),
              ),
              SizedBox(
                width: 84,
                child: Column(
                  children: [
                    if (_hasScore)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: ShapeDecoration(
                          color: AppColors.background,
                          shape: gameShape(
                            cut: 6,
                            side: BorderSide(
                              color: match.status == MatchStatus.live
                                  ? AppColors.live
                                  : AppColors.line,
                            ),
                          ),
                        ),
                        child: Text(
                          '$h : $a',
                          style: AppText.hud(
                            20,
                            color: match.status == MatchStatus.live
                                ? AppColors.live
                                : AppColors.ink,
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    MatchStatusBadge(match),
                  ],
                ),
              ),
              Expanded(
                child: _TeamSide(
                  match.awayTeam,
                  alignEnd: false,
                  dim: finished && a < h,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TeamSide extends StatelessWidget {
  const _TeamSide(this.team, {required this.alignEnd, this.dim = false});

  final Team team;
  final bool alignEnd;
  final bool dim; // 진 팀은 흐리게

  @override
  Widget build(BuildContext context) {
    final name = Flexible(
      child: Text(
        team.shortName,
        overflow: TextOverflow.ellipsis,
        textAlign: alignEnd ? TextAlign.end : TextAlign.start,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: dim ? AppColors.muted : AppColors.ink,
        ),
      ),
    );
    final crest = TeamCrest(team, size: 30);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => TeamDetailScreen.open(context, team.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: alignEnd
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          children: alignEnd
              ? [name, const SizedBox(width: 10), crest]
              : [crest, const SizedBox(width: 10), name],
        ),
      ),
    );
  }
}

/// 가로 스크롤용 경기 카드 (홈 화면 "다가오는 경기")
class MatchCard extends StatelessWidget {
  const MatchCard(this.match, {super.key, this.width = 200});

  final Match match;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget team(Team t) => Expanded(
      child: InkWell(
        onTap: () => TeamDetailScreen.open(context, t.id),
        child: Column(
          children: [
            TeamCrest(t, size: 44),
            const SizedBox(height: 8),
            Text(
              t.shortName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ],
        ),
      ),
    );
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Text(
                formatMatchDate(match.utcDate),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  team(match.homeTeam),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 22),
                    child: Text(
                      'VS',
                      style: AppText.hud(16, color: AppColors.accent),
                    ),
                  ),
                  team(match.awayTeam),
                ],
              ),
              const SizedBox(height: 10),
              MatchStatusBadge(match),
            ],
          ),
        ),
      ),
    );
  }
}
