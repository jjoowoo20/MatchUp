import 'package:flutter/material.dart';

import '../../core/labels.dart';
import '../../core/theme.dart';
import '../../models/favorite.dart';
import '../../models/match.dart';
import '../../models/player.dart';
import '../../models/team_detail.dart';
import '../../services/favorites_service.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/match_tile.dart';
import '../../widgets/section.dart';
import '../../widgets/team_crest.dart';
import '../auth/require_login.dart';
import '../player/player_detail_screen.dart';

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
        SnackBar(content: Text('${f.name}을(를) 즐겨찾기에 추가했어요')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('즐겨찾기 실패: $e')));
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
            foregroundColor: data != null ? Colors.white : null,
            actions: [
              if (data != null)
                IconButton(
                  tooltip: '구단 즐겨찾기',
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

  static const _positionOrder = ['GK', 'DF', 'MF', 'FW'];
  static const _positionNames = {
    'GK': '골키퍼',
    'DF': '수비수',
    'MF': '미드필더',
    'FW': '공격수',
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
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: TeamCrest(team, size: 72),
              ),
              const SizedBox(height: 14),
              Text(
                team.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (detail.venue != null)
                    HeaderChip(detail.venue!, icon: Icons.stadium_outlined),
                  if (detail.founded != null)
                    HeaderChip('창단 ${detail.founded}', icon: Icons.history),
                  if (detail.coach != null)
                    HeaderChip('감독 ${detail.coach}', icon: Icons.sports),
                ],
              ),
            ],
          ),
        ),
        const SectionHeader('최근 경기'),
        if (recent.isEmpty)
          const CardList(children: [EmptyView('최근 경기가 없습니다')])
        else
          CardList(
            children: [for (final m in recent) MatchTile(m, showDate: true)],
          ),
        SectionHeader('선수 명단 (${detail.squad.length})'),
        for (final k in keys) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Text(
              _positionNames[k] ?? k,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          CardList(
            children: [
              for (final p in groups[k]!)
                ListTile(
                  onTap: () => PlayerDetailScreen.open(context, p.id),
                  leading: InitialAvatar(
                    name: p.name,
                    colorSeed: team.id,
                    size: 40,
                  ),
                  title: Text(
                    p.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: p.nationality == null ? null : Text(p.nationality!),
                  trailing: IconButton(
                    tooltip: '선수 즐겨찾기',
                    icon: const Icon(
                      Icons.star_border_rounded,
                      color: AppColors.muted,
                    ),
                    onPressed: () => onFavoritePlayer(
                      Favorite(
                        type: FavoriteType.player,
                        targetId: p.id,
                        name: p.name,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
