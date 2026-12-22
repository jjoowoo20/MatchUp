import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/labels.dart';
import '../../core/theme.dart';
import '../../models/favorite.dart';
import '../../models/player_detail.dart';
import '../../services/favorites_service.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/game_ui.dart';
import '../../widgets/match_tile.dart';
import '../../widgets/section.dart';
import '../../widgets/team_crest.dart';
import '../auth/require_login.dart';
import '../team/team_detail_screen.dart';
import '../../core/i18n.dart';
import '../../core/league.dart';

/// 선수 상세: 프로필 + 시즌 기록(출전, 득점, 도움...) + 소개 + 최근 경기
class PlayerDetailScreen extends StatefulWidget {
  const PlayerDetailScreen({super.key, required this.playerId});

  final int playerId;

  static Future<void> open(BuildContext context, int playerId) =>
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PlayerDetailScreen(playerId: playerId),
        ),
      );

  @override
  State<PlayerDetailScreen> createState() => _PlayerDetailScreenState();
}

class _PlayerDetailScreenState extends State<PlayerDetailScreen> {
  final _football = FootballService();
  final _favorites = FavoritesService();
  late Future<PlayerDetail> _future = _football.getPlayer(widget.playerId);

  Future<void> _addFavorite(PlayerDetail p) async {
    if (!await ensureLoggedIn(context) || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _favorites.add(
        Favorite(
          type: FavoriteType.player,
          targetId: p.id,
          name: p.name,
          imageUrl: p.profile?.photo,
        ),
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            tr(
              '${p.displayName}을(를) 즐겨찾기에 추가했어요',
              'Added ${p.name} to favorites',
            ),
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
    return FutureBuilder<PlayerDetail>(
      future: _future,
      builder: (context, snap) {
        final p = snap.data;
        return Scaffold(
          extendBodyBehindAppBar: p != null,
          appBar: AppBar(
            backgroundColor: p != null ? Colors.transparent : null,
            foregroundColor: p != null ? Colors.white : null,
            actions: [
              if (p != null)
                IconButton(
                  tooltip: tr('선수 즐겨찾기', 'Favorite player'),
                  icon: const Icon(Icons.star_border_rounded),
                  onPressed: () => _addFavorite(p),
                ),
            ],
          ),
          body: AsyncView<PlayerDetail>(
            future: _future,
            onRetry: () =>
                setState(() => _future = _football.getPlayer(widget.playerId)),
            builder: (context, p) => ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _Header(p),
                SectionHeader(
                  tr(
                    '이번 시즌 ${LeagueState.current.value.label} 기록',
                    'This season · ${LeagueState.current.value.label}',
                  ),
                ),
                _StatsGrid(p.stats),
                if (p.profile?.description != null) ...[
                  SectionHeader(tr('소개', 'About')),
                  _Description(p.profile!.description!),
                ],
                SectionHeader(tr('최근 경기', 'Recent matches')),
                if (p.recentMatches.isEmpty)
                  CardList(
                    children: [
                      EmptyView(tr('최근 경기 정보가 없습니다', 'No recent matches')),
                    ],
                  )
                else
                  CardList(
                    children: [
                      for (final m in p.recentMatches)
                        MatchTile(m, showDate: true),
                    ],
                  ),
                if (p.profile?.source != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      tr(
                        '프로필 정보 제공: ${p.profile!.source}',
                        'Profile data: ${p.profile!.source}',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.p);
  final PlayerDetail p;

  @override
  Widget build(BuildContext context) {
    final pos = positionLabel(p.position);
    final info = <(IconData, String)>[
      if (p.nationality != null) (Icons.flag_outlined, p.nationality!),
      if (p.dateOfBirth != null)
        (
          Icons.cake_outlined,
          tr(
            '${formatApiDate(p.dateOfBirth!)} (${p.age}세)',
            '${formatApiDate(p.dateOfBirth!)} (age ${p.age})',
          ),
        ),
      if (p.profile?.height != null) (Icons.height, p.profile!.height!),
      if (p.profile?.weight != null)
        (Icons.monitor_weight_outlined, p.profile!.weight!),
      if (p.profile?.birthPlace != null)
        (Icons.place_outlined, p.profile!.birthPlace!),
    ];
    final dob = p.dateOfBirth == null ? null : formatApiDate(p.dateOfBirth!);

    return GradientHeader(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PlayerCard(
                width: 150,
                name: p.name,
                displayName: p.displayName,
                position: pos,
                team: p.team,
                dateOfBirth: dob,
                photoUrl: p.profile?.photo,
                headline: p.shirtNumber == null ? null : '${p.shirtNumber}',
                headlineLabel: p.shirtNumber == null ? null : 'NO.',
                tier: CardTier.gold,
                stats: [
                  ('APP', '${p.stats?.appearances ?? '-'}'),
                  ('GL', '${p.stats?.goals ?? '-'}'),
                  ('AST', '${p.stats?.assists ?? '-'}'),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      pos,
                      style: AppText.hud(18, color: AppColors.position(pos)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p.displayName.toUpperCase(),
                      style: AppText.hud(24).copyWith(height: 1.15),
                    ),
                    if (p.team != null) ...[
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () => TeamDetailScreen.open(context, p.team!.id),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                          decoration: ShapeDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            shape: gameShape(
                              cut: 6,
                              side: BorderSide(
                                color: AppColors.accent.withValues(alpha: 0.4),
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TeamCrest(p.team!, size: 22),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  p.team!.shortName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (info.isNotEmpty) ...[
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (icon, label) in info)
                    HeaderChip(label, icon: icon),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid(this.stats);
  final PlayerSeasonStats? stats;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    if (s == null) {
      return CardList(
        children: [
          MessageView(
            icon: Icons.query_stats,
            title: tr('기록 정보가 없어요', 'No stats available'),
            message: tr(
              '사용 중인 API 플랜에서 제공하지 않을 수 있어요',
              'The current data source may not provide them',
            ),
            compact: true,
          ),
        ],
      );
    }
    // 게이지 최대값: 한 시즌(38경기) 기준 대략적인 상한
    final items = <(String, int?, int, Color)>[
      (tr('출전', 'Apps'), s.appearances, 38, AppColors.cyan),
      (tr('득점', 'Goals'), s.goals, 30, AppColors.accent),
      (tr('도움', 'Assists'), s.assists, 20, AppColors.mf),
      (tr('출전 시간(분)', 'Minutes'), s.minutesPlayed, 3420, AppColors.cyan),
      (tr('경고', 'Yellow cards'), s.yellowCards, 12, AppColors.europaLeague),
      (tr('퇴장', 'Red cards'), s.redCards, 3, AppColors.relegation),
    ].where((e) => e.$2 != null).toList();

    return CardList(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            children: [
              for (final (label, value, max, color) in items)
                StatBar(label: label, value: value!, max: max, color: color),
            ],
          ),
        ),
      ],
    );
  }
}

class _Description extends StatefulWidget {
  const _Description(this.text);
  final String text;

  @override
  State<_Description> createState() => _DescriptionState();
}

class _DescriptionState extends State<_Description> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        child: InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.text,
                  style: const TextStyle(height: 1.5),
                  maxLines: _expanded ? null : 4,
                  overflow: _expanded ? null : TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  _expanded ? tr('접기', 'Show less') : tr('더보기', 'Show more'),
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
