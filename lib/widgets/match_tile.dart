import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../models/match.dart';
import '../models/team.dart';
import '../screens/team/team_detail_screen.dart';
import 'team_crest.dart';

/// 경기 상태 뱃지: LIVE / 종료 / 시작 시간
class MatchStatusBadge extends StatelessWidget {
  const MatchStatusBadge(this.match, {super.key});

  final Match match;

  @override
  Widget build(BuildContext context) {
    final live = match.status == MatchStatus.live;
    final (label, fg, bg) = switch (match.status) {
      MatchStatus.live => ('LIVE', Colors.white, AppColors.live),
      MatchStatus.finished => (
        tr('종료', 'FT'),
        AppColors.muted,
        AppColors.panelHigh,
      ),
      _ => (
        formatMatchTime(match.utcDate),
        AppColors.accent,
        AppColors.accent.withValues(alpha: 0.14),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: ShapeDecoration(color: bg, shape: pill()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (live) ...[
            const CircleAvatar(radius: 3, backgroundColor: Colors.white),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

bool _hasScore(Match m) =>
    m.status == MatchStatus.finished || m.status == MatchStatus.live;

/// 경기 한 줄: 홈팀 | 스코어 or 시간 | 원정팀 (구단·선수 화면의 목록)
class MatchTile extends StatelessWidget {
  const MatchTile(this.match, {super.key, this.showDate = false});

  final Match match;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final h = match.homeScore ?? 0, a = match.awayScore ?? 0;
    final finished = match.status == MatchStatus.finished;
    final live = match.status == MatchStatus.live;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        children: [
          if (showDate)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                [formatMatchDate(match.utcDate), ?_round(match)].join(' · '),
                style: TextStyle(color: AppColors.muted, fontSize: 12),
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
                width: 92,
                child: Column(
                  children: [
                    if (_hasScore(match)) ...[
                      Text(
                        '$h - $a',
                        style: AppText.hud(
                          22,
                          color: live ? AppColors.live : AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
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

String? _round(Match m) => m.matchday == null
    ? null
    : tr('${m.matchday}라운드', 'Matchday ${m.matchday}');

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
          fontWeight: FontWeight.w700,
          color: dim ? AppColors.muted : AppColors.ink,
        ),
      ),
    );
    final crest = TeamCrest(team, size: 32);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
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

/// 경기 카드: 위쪽 홈에 시간, 양쪽에 동그란 엠블럼과 이름, 가운데 VS 또는 점수
class MatchCard extends StatelessWidget {
  const MatchCard(this.match, {super.key, this.width, this.large = false});

  final Match match;
  final double? width;

  /// 홈 맨 위의 주요 경기: 더 크게
  final bool large;

  @override
  Widget build(BuildContext context) {
    final live = match.status == MatchStatus.live;
    final finished = match.status == MatchStatus.finished;
    final h = match.homeScore ?? 0, a = match.awayScore ?? 0;
    final crest = large ? 92.0 : 62.0;
    final top = [
      formatMatchDate(match.utcDate),
      if (!finished) formatMatchTime(match.utcDate),
    ].join('  ');

    return SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          gradient: AppColors.cardGradient,
          shape: appShape(
            radius: 28,
            side: BorderSide(color: live ? AppColors.live : AppColors.line),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Notch(top),
            Padding(
              padding: EdgeInsets.fromLTRB(12, large ? 14 : 8, 12, 12),
              child: Row(
                children: [
                  _CardTeam(
                    match.homeTeam,
                    size: crest,
                    dim: finished && h < a,
                  ),
                  SizedBox(
                    width: large ? 120 : 84,
                    child: Center(
                      child: _hasScore(match)
                          ? Text(
                              '$h - $a',
                              style: AppText.hud(
                                large ? 40 : 26,
                                color: live ? AppColors.live : AppColors.ink,
                              ),
                            )
                          : Text('VS', style: AppText.hud(large ? 36 : 24)),
                    ),
                  ),
                  _CardTeam(
                    match.awayTeam,
                    size: crest,
                    dim: finished && a < h,
                  ),
                ],
              ),
            ),
            // 가운데가 밝은 청록 줄
            Container(
              height: 1.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.accent.withValues(alpha: 0),
                    AppColors.accent.withValues(alpha: 0.8),
                    AppColors.accent.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 9, 14, 11),
              child: Row(
                children: [
                  Icon(Icons.sports_soccer, size: 15, color: AppColors.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _round(match) ?? tr('경기', 'Match'),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ),
                  if (_hasScore(match))
                    MatchStatusBadge(match)
                  else
                    Text(
                      tr('예정', 'Upcoming'),
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 카드 위쪽 가운데의 사다리꼴 이름표
class _Notch extends StatelessWidget {
  const _Notch(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _NotchPainter(AppColors.accent.withValues(alpha: 0.2)),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(38, 9, 38, 10),
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
    ),
  );
}

class _NotchPainter extends CustomPainter {
  _NotchPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final path = Path()
      ..moveTo(0, 1)
      ..lineTo(s.width, 1)
      ..lineTo(s.width - 28, s.height - 6)
      ..quadraticBezierTo(s.width - 33, s.height, s.width - 42, s.height)
      ..lineTo(42, s.height)
      ..quadraticBezierTo(33, s.height, 28, s.height - 6)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_NotchPainter old) => old.color != color;
}

class _CardTeam extends StatelessWidget {
  const _CardTeam(this.team, {required this.size, this.dim = false});

  final Team team;
  final double size;
  final bool dim;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => TeamDetailScreen.open(context, team.id),
      child: Column(
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.panelHigh,
              border: Border.all(color: AppColors.line),
            ),
            child: TeamCrest(team, size: size * 0.64),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: ShapeDecoration(
              color: AppColors.accent.withValues(alpha: 0.13),
              shape: pill(),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                team.shortName,
                maxLines: 1,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: size > 80 ? 16 : 13,
                  color: dim ? AppColors.muted : AppColors.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// 경기 카드를 화면 폭에 맞춰 1~3줄로 늘어놓는다
class MatchGrid extends StatelessWidget {
  const MatchGrid(this.matches, {super.key});

  final List<Match> matches;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: LayoutBuilder(
      builder: (context, c) {
        final columns = (c.maxWidth / 340).floor().clamp(1, 3);
        final width = (c.maxWidth - _gap * (columns - 1)) / columns;
        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final m in matches) MatchCard(m, width: width.floorToDouble()),
          ],
        );
      },
    ),
  );
}
