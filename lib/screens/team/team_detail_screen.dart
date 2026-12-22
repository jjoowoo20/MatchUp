import 'package:flutter/material.dart';

import '../../core/config.dart';
import '../../core/countries_ko.dart';
import '../../core/labels.dart';
import '../../core/theme.dart';
import '../../models/favorite.dart';
import '../../models/match.dart';
import '../../models/player.dart';
import '../../models/team_detail.dart';
import '../../services/favorites_service.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/game_ui.dart';
import '../../widgets/match_tile.dart';
import '../../widgets/section.dart';
import '../../widgets/team_crest.dart';
import '../auth/require_login.dart';
import '../player/player_detail_screen.dart';
import 'lineup_pitch.dart';
import '../../core/i18n.dart';

/// 구단 정보: 기본 정보 + 최근 경기 결과 + 포지션별 선수 명단
class TeamDetailScreen extends StatefulWidget {
  const TeamDetailScreen({super.key, required this.teamId});

  final int teamId;

  static Future<void> open(BuildContext context, int teamId) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => TeamDetailScreen(teamId: teamId)));

  @override
  State<TeamDetailScreen> createState() => _TeamDetailScreenState();
}

class _TeamDetailScreenState extends State<TeamDetailScreen> {
  final _football = FootballService();
  final _favorites = FavoritesService();
  late Future<(TeamDetail, List<Match>)> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = (
      _football.getTeam(widget.teamId),
      _football.getTeamRecentMatches(widget.teamId),
    ).wait;
  }

  Future<void> _addFavorite(Favorite f) async {
    if (!await ensureLoggedIn(context) || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _favorites.add(f);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            tr('${f.name}을(를) 즐겨찾기에 추가했어요', 'Added ${f.name} to favorites'),
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(tr('즐겨찾기 실패: $e', 'Failed to add favorite: $e')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(TeamDetail, List<Match>)>(
      future: _future,
      builder: (context, snap) {
        final data = snap.data;
        return Scaffold(
          extendBodyBehindAppBar: data != null,
          appBar: AppBar(
            backgroundColor: data != null ? Colors.transparent : null,

            actions: [
              if (data != null)
                IconButton(
                  tooltip: tr('구단 즐겨찾기', 'Favorite club'),
                  icon: const Icon(Icons.star_border_rounded),
                  onPressed: () => _addFavorite(
                    Favorite(
                      type: FavoriteType.team,
                      targetId: data.$1.team.id,
                      name: data.$1.team.shortName,
                      imageUrl: data.$1.team.crest,
                    ),
                  ),
                ),
            ],
          ),
          body: AsyncView<(TeamDetail, List<Match>)>(
            future: _future,
            onRetry: () => setState(_load),
            builder: (context, data) => _TeamBody(
              detail: data.$1,
              recent: data.$2,
              onFavoritePlayer: _addFavorite,
            ),
          ),
        );
      },
    );
  }
}

class _TeamBody extends StatelessWidget {
  const _TeamBody({
    required this.detail,
    required this.recent,
    required this.onFavoritePlayer,
  });

  final TeamDetail detail;
  final List<Match> recent;
  final void Function(Favorite) onFavoritePlayer;

  /// 사진 위에서도 글자가 읽히게 배경색으로 번지는 그림자
  static List<Shadow> get _halo => [
    Shadow(color: AppColors.background, blurRadius: 10),
    Shadow(color: AppColors.background, blurRadius: 24),
  ];

  static const _positionOrder = ['GK', 'DF', 'MF', 'FW'];
  static Map<String, String> get _positionNames => {
    'GK': tr('골키퍼', 'Goalkeepers'),
    'DF': tr('수비수', 'Defenders'),
    'MF': tr('미드필더', 'Midfielders'),
    'FW': tr('공격수', 'Forwards'),
  };

  @override
  Widget build(BuildContext context) {
    final team = detail.team;
    final groups = <String, List<Player>>{};
    for (final p in detail.squad) {
      groups.putIfAbsent(positionLabel(p.position), () => []).add(p);
    }
    final keys = [
      ..._positionOrder.where(groups.containsKey),
      ...groups.keys.where((k) => !_positionOrder.contains(k)),
    ];

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        GradientHeader(
          photo: detail.history?.photo,
          photoFocus: detail.history?.focus ?? 0.4,
          caption: detail.history == null
              ? null
              : _HistoryCaption(detail.history!),
          child: Column(
            children: [
              Container(
                width: 132,
                height: 132,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.accent.withValues(alpha: 0.22),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: TeamCrest(team, size: 100),
              ),
              const SizedBox(height: 10),
              Text(
                team.name,
                textAlign: TextAlign.center,
                style: AppText.hud(24).copyWith(shadows: _halo),
              ),
              if (team.tla != null) ...[
                const SizedBox(height: 6),
                Text(
                  team.tla!,
                  style: AppText.caps.copyWith(
                    color: AppColors.accent,
                    shadows: _halo,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (detail.displayVenue != null)
                    HeaderChip(
                      detail.displayVenue!,
                      icon: Icons.stadium_outlined,
                    ),
                  if (detail.founded != null)
                    HeaderChip(
                      tr('창단 ${detail.founded}년', 'Founded ${detail.founded}'),
                      leading: TeamCrest(team, size: 18),
                    ),
                  if (detail.coach != null)
                    // 상체 사진이 이름표 위에 서 있는 모양
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (detail.hasCoachPhoto)
                          Image.network(
                            AppConfig.coachPhotoUrl(team.id, detail.coach!),
                            height: 120,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const SizedBox(),
                          ),
                        HeaderChip(
                          tr(
                            '감독 ${detail.displayCoach}',
                            'Manager ${detail.displayCoach}',
                          ),
                          icon: Icons.sports,
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
        SectionHeader(tr('최근 경기', 'Recent matches')),
        if (recent.isEmpty)
          CardList(
            children: [EmptyView(tr('최근 경기가 없습니다', 'No recent matches'))],
          )
        else
          CardList(
            children: [for (final m in recent) MatchTile(m, showDate: true)],
          ),
        SectionHeader(
          tr(
            '선수 명단 (${detail.squad.length})',
            'Squad (${detail.squad.length})',
          ),
        ),
        for (final k in keys) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                Text(
                  // 1군 명단에 막 올라온 유스 선수는 포지션이 비어 있을 때가 있다
                  k == '-' ? tr('유스', 'YOUTH') : k,
                  style: AppText.hud(16, color: AppColors.position(k)),
                ),
                const SizedBox(width: 8),
                Text(
                  _positionNames[k] ?? tr('포지션 미등록', 'Position not listed'),
                  style: TextStyle(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(child: Divider()),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LayoutBuilder(
              builder: (context, c) {
                // 폭에 맞춰 한 줄에 3~5장
                final perRow = (c.maxWidth / 130).floor().clamp(3, 5);
                final w = (c.maxWidth - (perRow - 1) * 10) / perRow;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final p in groups[k]!)
                      PlayerCard(
                        width: w,
                        name: p.name,
                        displayName: p.displayName,
                        position: k == '-' ? '' : k,
                        team: team,
                        dateOfBirth: p.dateOfBirth,
                        headline: p.shirtNumber?.toString(),
                        headlineLabel: p.shirtNumber == null ? null : 'NO.',
                        stats: [
                          ('AGE', _age(p.dateOfBirth)),
                          ('NAT', countryCode(p.nationality)),
                        ],
                        badge: InkWell(
                          onTap: () => onFavoritePlayer(
                            Favorite(
                              type: FavoriteType.player,
                              targetId: p.id,
                              name: p.name,
                            ),
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(
                              Icons.star_border_rounded,
                              size: 20,
                              color: AppColors.muted,
                              semanticLabel: tr('선수 즐겨찾기', 'Favorite player'),
                            ),
                          ),
                        ),
                        onTap: () => PlayerDetailScreen.open(context, p.id),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (detail.lineup case final lineup?) ...[
          SectionHeader(
            tr('포메이션 ${lineup.formation}', 'Formation ${lineup.formation}'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LineupPitch(
              lineup,
              onTapPlayer: (id) => PlayerDetailScreen.open(context, id),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Text(
              tr(
                '최근 ${lineup.matches}경기 중 ${lineup.used}경기에서 쓴 포메이션 · '
                    '${lineup.date.replaceAll('-', '.')} 경기 선발',
                'Used in ${lineup.used} of the last ${lineup.matches} matches · '
                    'Line-up from ${lineup.date}',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
        ],
      ],
    );
  }

  static String _age(String? dob) {
    final d = dob == null ? null : DateTime.tryParse(dob);
    if (d == null) return '-';
    final now = DateTime.now();
    final had =
        now.month > d.month || (now.month == d.month && now.day >= d.day);
    return '${now.year - d.year - (had ? 0 : 1)}';
  }
}

/// 뒷배경 사진이 어떤 순간인지와 사진 출처
class _HistoryCaption extends StatelessWidget {
  const _HistoryCaption(this.history);
  final ClubHistory history;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width - 140,
    ),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: ShapeDecoration(
        color: AppColors.background.withValues(alpha: 0.55),
        shape: appShape(radius: 16, side: BorderSide.none),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            history.title,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            tr('사진 ${history.credit}', 'Photo ${history.credit}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.ink.withValues(alpha: 0.75),
              fontSize: 10,
            ),
          ),
        ],
      ),
    ),
  );
}
