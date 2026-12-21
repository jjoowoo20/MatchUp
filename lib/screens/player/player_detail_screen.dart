import 'package:flutter/material.dart';

import '../auth/require_login.dart';
import '../../core/formatters.dart';
import '../../core/labels.dart';
import '../../models/favorite.dart';
import '../../models/player_detail.dart';
import '../../services/favorites_service.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/match_tile.dart';
import '../../widgets/team_crest.dart';
import '../team/team_detail_screen.dart';

/// 선수 상세: 프로필 + 시즌 기록(출전, 득점, 도움...) + 최근 경기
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
        SnackBar(content: Text('${p.name} 즐겨찾기에 추가했습니다.')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('즐겨찾기 실패: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('선수 정보'),
        actions: [
          FutureBuilder<PlayerDetail>(
            future: _future,
            builder: (context, snap) => IconButton(
              tooltip: '선수 즐겨찾기',
              icon: const Icon(Icons.star_border),
              onPressed: snap.hasData ? () => _addFavorite(snap.data!) : null,
            ),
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
            _ProfileHeader(p),
            const _SectionTitle('이번 시즌 기록'),
            _StatsGrid(p.stats),
            if (p.profile?.description != null) ...[
              const _SectionTitle('소개'),
              _Description(p.profile!.description!),
            ],
            const _SectionTitle('최근 경기'),
            if (p.recentMatches.isEmpty)
              const ListTile(title: Text('최근 경기 정보가 없습니다.'))
            else
              for (final m in p.recentMatches) MatchTile(m, showDate: true),
            if (p.profile?.source != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '프로필 정보 제공: ${p.profile!.source}',
                  style: Theme.of(context).textTheme.labelSmall,
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader(this.p);
  final PlayerDetail p;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photo = p.profile?.photo;
    final info = <(String, String)>[
      ('포지션', positionLabel(p.position)),
      if (p.nationality != null) ('국적', p.nationality!),
      if (p.dateOfBirth != null)
        ('생년월일', '${formatApiDate(p.dateOfBirth!)} (${p.age}세)'),
      if (p.profile?.birthPlace != null) ('출생지', p.profile!.birthPlace!),
      if (p.profile?.height != null) ('키', p.profile!.height!),
      if (p.profile?.weight != null) ('몸무게', p.profile!.weight!),
    ];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 44,
                backgroundColor: theme.colorScheme.primaryContainer,
                foregroundImage: photo != null ? NetworkImage(photo) : null,
                child: const Icon(Icons.person, size: 44),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (p.shirtNumber != null)
                      Text(
                        '#${p.shirtNumber}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    Text(
                      p.name,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (p.team != null)
                      InkWell(
                        onTap: () => TeamDetailScreen.open(context, p.team!.id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              TeamCrest(p.team!, size: 20),
                              const SizedBox(width: 6),
                              Text(p.team!.shortName),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (k, v) in info)
                Chip(
                  label: Text('$k  $v'),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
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
      return const ListTile(
        title: Text('기록 정보가 없습니다.'),
        subtitle: Text('사용 중인 API 플랜에서 제공하지 않을 수 있습니다.'),
      );
    }
    final items = <(String, int?)>[
      ('출전', s.appearances),
      ('득점', s.goals),
      ('도움', s.assists),
      ('출전 시간(분)', s.minutesPlayed),
      ('경고', s.yellowCards),
      ('퇴장', s.redCards),
    ].where((e) => e.$2 != null).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.6,
        children: [
          for (final (label, value) in items)
            Card(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$value',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(label, style: Theme.of(context).textTheme.labelSmall),
                ],
              ),
            ),
        ],
      ),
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
    return InkWell(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.text,
              maxLines: _expanded ? null : 4,
              overflow: _expanded ? null : TextOverflow.ellipsis,
            ),
            Text(
              _expanded ? '접기' : '더보기',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}
