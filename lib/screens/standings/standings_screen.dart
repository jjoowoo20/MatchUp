import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/standing.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/team_crest.dart';
import '../team/team_detail_screen.dart';
import '../../core/i18n.dart';
import '../../core/league.dart';
import '../../widgets/glow.dart';
import '../../widgets/league_tabs.dart';

/// 리그 순위표: 순위, 경기수, 승/무/패, 득실차, 승점 + 유럽대항전/강등권 표시
class StandingsScreen extends StatefulWidget {
  const StandingsScreen({super.key});

  @override
  State<StandingsScreen> createState() => _StandingsScreenState();
}

bool get _isChampionsLeague =>
    LeagueState.current.value == League.championsLeague;
bool get _isKLeague => LeagueState.current.value == League.kLeague;

/// 순위 구역
/// - 리그: 1~4 챔스, 5 유로파, 하위 3팀 강등
/// - 분데스리가: 마지막 두 팀만 바로 강등, 그 위 한 팀은 승강 플레이오프
/// - K리그1: 1~3 아챔 엘리트(3위는 플레이오프), 4 ACL2, 꼴찌는 승강 플레이오프
/// - 챔피언스리그: 1~8 16강 직행, 9~24 플레이오프, 25위부터 탈락
Color? _zoneColor(int position, int total) {
  if (_isChampionsLeague) {
    if (position <= 8) return AppColors.championsLeague;
    if (position <= 24) return AppColors.europaLeague;
    return AppColors.relegation;
  }
  if (_isKLeague) {
    if (position <= 3) return AppColors.championsLeague;
    if (position == 4) return AppColors.europaLeague;
    return position == total ? AppColors.relegation : null;
  }
  if (position <= 4) return AppColors.championsLeague;
  if (position == 5) return AppColors.europaLeague;
  final direct = LeagueState.current.value == League.bundesliga ? 2 : 3;
  if (total >= 10 && position > total - direct) return AppColors.relegation;
  return null;
}

class _StandingsScreenState extends State<StandingsScreen> {
  final _service = FootballService();
  late Future<List<Standing>> _future = _service.getStandings();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: glowAppBar(
        title: tr('리그 순위', 'League table'),
        bottom: const LeagueTabs(),
      ),
      body: AsyncView<List<Standing>>(
        future: _future,
        onRetry: () => setState(() => _future = _service.getStandings()),
        builder: (context, rows) => RefreshIndicator(
          onRefresh: () async {
            setState(() => _future = _service.getStandings());
            await _future;
          },
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 4, 16, bottomSpace(context)),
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
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: _isChampionsLeague
                    ? [
                        _Legend(
                          AppColors.championsLeague,
                          tr('16강 직행', 'Round of 16'),
                        ),
                        _Legend(
                          AppColors.europaLeague,
                          tr('16강 플레이오프', 'Knockout play-offs'),
                        ),
                        _Legend(AppColors.relegation, tr('탈락', 'Eliminated')),
                      ]
                    : [
                        _Legend(
                          AppColors.championsLeague,
                          _isKLeague
                              ? tr('아시아 챔피언스리그 엘리트', 'ACL Elite')
                              : tr('챔피언스리그', 'Champions League'),
                        ),
                        _Legend(
                          AppColors.europaLeague,
                          _isKLeague
                              ? tr('아시아 챔피언스리그 2', 'ACL Two')
                              : tr('유로파리그', 'Europa League'),
                        ),
                        _Legend(
                          AppColors.relegation,
                          _isKLeague
                              ? tr('승강 플레이오프', 'Relegation play-off')
                              : tr('강등', 'Relegation'),
                        ),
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
      fontSize: header ? 11 : 14,
      color: header ? AppColors.muted : AppColors.ink,
      fontWeight: header ? FontWeight.w800 : FontWeight.w500,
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
            style: header
                ? base
                : AppText.hud(15, color: zone ?? AppColors.muted),
          ),
          if (!header) ...[
            TeamCrest(s.team, size: 26),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              header ? tr('팀', 'Team') : s.team.shortName,
              overflow: TextOverflow.ellipsis,
              style: base.copyWith(fontWeight: header ? null : FontWeight.w800),
            ),
          ),
          num(header ? tr('경기', 'P') : '${s.playedGames}'),
          num(header ? tr('승', 'W') : '${s.won}', w: 26),
          num(header ? tr('무', 'D') : '${s.draw}', w: 26),
          num(header ? tr('패', 'L') : '${s.lost}', w: 26),
          num(
            header
                ? tr('득실', 'GD')
                : '${s.goalDifference > 0 ? '+' : ''}${s.goalDifference}',
            w: 36,
          ),
          num(
            header ? tr('승점', 'Pts') : '${s.points}',
            w: 40,
            style: header ? base : AppText.hud(16, color: AppColors.accent),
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
        decoration: ShapeDecoration(color: color, shape: pill()),
      ),
      const SizedBox(width: 6),
      Text(label, style: TextStyle(fontSize: 12, color: AppColors.muted)),
    ],
  );
}
