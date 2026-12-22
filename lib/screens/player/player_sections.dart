import 'package:flutter/material.dart';

import '../../core/i18n.dart';
import '../../core/league.dart';
import '../../core/theme.dart';
import '../../models/career.dart';
import '../../widgets/section.dart';
import '../../widgets/team_crest.dart';
import '../team/team_detail_screen.dart';

/// 클럽/대표팀 경력 연표 (오래된 순, 지금 팀은 강조)
class CareerTimeline extends StatelessWidget {
  const CareerTimeline(this.spells, {super.key});

  final List<CareerSpell> spells;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            for (final (i, s) in spells.indexed)
              _SpellRow(s, first: i == 0, last: i == spells.length - 1),
          ],
        ),
      ),
    ),
  );
}

class _SpellRow extends StatelessWidget {
  const _SpellRow(this.s, {required this.first, required this.last});

  final CareerSpell s;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final color = s.current ? AppColors.accent : AppColors.muted;
    Widget line(bool hidden) => Expanded(
      child: Container(
        width: 2,
        color: hidden ? Colors.transparent : AppColors.line,
      ),
    );
    final record = [
      if (s.appearances != null)
        tr('${s.appearances}경기', '${s.appearances} apps'),
      if (s.goals != null) tr('${s.goals}골', '${s.goals} goals'),
    ].join(' · ');

    return InkWell(
      onTap: s.teamId == null
          ? null
          : () => TeamDetailScreen.open(context, s.teamId!),
      child: IntrinsicHeight(
        child: Row(
          children: [
            const SizedBox(width: 16),
            // 연표 선과 점
            SizedBox(
              width: 14,
              child: Column(
                children: [
                  line(first),
                  Transform.rotate(
                    angle: 0.785,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: s.current ? color : AppColors.panel,
                        border: Border.all(color: color, width: 2),
                      ),
                    ),
                  ),
                  line(last),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (s.team.crest != null)
              TeamCrest(s.team, size: 30)
            else
              const SizedBox(
                width: 30,
                child: Icon(
                  Icons.shield_outlined,
                  size: 26,
                  color: AppColors.muted,
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.period,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            s.team.name,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (s.loan) ...[
                          const SizedBox(width: 8),
                          _Tag(tr('임대', 'Loan'), AppColors.europaLeague),
                        ],
                        if (s.youth) ...[
                          const SizedBox(width: 8),
                          _Tag(tr('유스', 'Youth'), AppColors.cyan),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            if (record.isNotEmpty)
              Text(
                record,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            const SizedBox(width: 16),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: ShapeDecoration(
      color: color.withValues(alpha: 0.15),
      shape: gameShape(cut: 4, side: BorderSide.none),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800),
    ),
  );
}

/// 이름 - 값 표 (프로필, 수상)
class InfoRows extends StatelessWidget {
  const InfoRows(this.rows, {super.key});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) => CardList(
    children: [
      for (final (label, value) in rows)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 92,
                child: Text(
                  label,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// 대회별 기록 표 (출전 / 골 / 도움 / 득점 순위)
class CompetitionTable extends StatelessWidget {
  const CompetitionTable(this.stats, {super.key});

  final List<CompetitionStat> stats;

  @override
  Widget build(BuildContext context) {
    Widget row(String name, List<String> cells, {bool head = false}) {
      final style = TextStyle(
        color: head ? AppColors.muted : AppColors.ink,
        fontSize: head ? 12 : 14,
        fontWeight: head ? FontWeight.w500 : FontWeight.w800,
      );
      return Padding(
        padding: EdgeInsets.fromLTRB(16, head ? 10 : 12, 16, head ? 8 : 12),
        child: Row(
          children: [
            Expanded(child: Text(name, style: style)),
            for (final c in cells)
              SizedBox(
                width: 52,
                child: Text(c, style: style, textAlign: TextAlign.center),
              ),
          ],
        ),
      );
    }

    String league(String code) => League.values
        .firstWhere(
          (l) => l.code == code,
          orElse: () => LeagueState.current.value,
        )
        .label;
    int sum(int Function(CompetitionStat) f) =>
        stats.fold(0, (total, s) => total + f(s));

    return CardList(
      children: [
        row(tr('대회', 'Competition'), [
          tr('출전', 'Apps'),
          tr('골', 'Goals'),
          tr('도움', 'Ast'),
          tr('득점순위', 'Rank'),
        ], head: true),
        for (final s in stats)
          row(league(s.league), [
            '${s.appearances}',
            '${s.goals}',
            '${s.assists}',
            s.goalRank == null ? '-' : tr('${s.goalRank}위', '#${s.goalRank}'),
          ]),
        if (stats.length > 1)
          row(tr('합계', 'Total'), [
            '${sum((s) => s.appearances)}',
            '${sum((s) => s.goals)}',
            '${sum((s) => s.assists)}',
            '',
          ]),
      ],
    );
  }
}
