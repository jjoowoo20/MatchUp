import 'package:flutter/material.dart';

import '../auth/require_login.dart';
import '../../core/labels.dart';
import '../../models/favorite.dart';
import '../../models/match.dart';
import '../../models/team_detail.dart';
import '../../services/favorites_service.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/match_tile.dart';
import '../../widgets/team_crest.dart';
import '../player/player_detail_screen.dart';

/// 구단 정보: 기본 정보 + 최근 경기 결과 + 선수 명단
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
        SnackBar(content: Text('${f.name} 즐겨찾기에 추가했습니다.')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('즐겨찾기 실패: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AsyncView<(TeamDetail, List<Match>)>(
      future: _future,
      onRetry: () => setState(_load),
      builder: (context, data) {
        final (detail, recent) = data;
        final team = detail.team;
        return Scaffold(
          appBar: AppBar(
            title: Text(team.shortName),
            actions: [
              IconButton(
                tooltip: '구단 즐겨찾기',
                icon: const Icon(Icons.star_border),
                onPressed: () => _addFavorite(
                  Favorite(
                    type: FavoriteType.team,
                    targetId: team.id,
                    name: team.shortName,
                    imageUrl: team.crest,
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            children: [
              ListTile(
                leading: TeamCrest(team, size: 48),
                title: Text(
                  team.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                subtitle: Text(
                  [
                    if (detail.venue != null) detail.venue!,
                    if (detail.founded != null) '창단 ${detail.founded}',
                    if (detail.coach != null) '감독 ${detail.coach}',
                  ].join(' · '),
                ),
              ),
              const _Header('최근 경기'),
              if (recent.isEmpty) const ListTile(title: Text('최근 경기가 없습니다.')),
              for (final m in recent) MatchTile(m, showDate: true),
              const _Header('선수 명단'),
              for (final p in detail.squad)
                ListTile(
                  dense: true,
                  title: Text(p.name),
                  onTap: () => PlayerDetailScreen.open(context, p.id),
                  subtitle: Text(
                    [
                      positionLabel(p.position),
                      if (p.nationality != null) p.nationality!,
                    ].join(' · '),
                  ),
                  trailing: IconButton(
                    tooltip: '선수 즐겨찾기',
                    icon: const Icon(Icons.star_border, size: 20),
                    onPressed: () => _addFavorite(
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
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}
