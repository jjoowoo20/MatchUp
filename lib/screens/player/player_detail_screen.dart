import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/labels.dart';
import '../../core/theme.dart';
import '../../models/favorite.dart';
import '../../models/player_detail.dart';
import '../../services/favorites_service.dart';
import '../../services/football_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/match_tile.dart';
import '../../widgets/section.dart';
import '../../widgets/team_crest.dart';
import '../auth/require_login.dart';
import '../team/team_detail_screen.dart';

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
        SnackBar(content: Text('${p.name}을(를) 즐겨찾기에 추가했어요')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('즐겨찾기 실패: $e')));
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
                  tooltip: '선수 즐겨찾기',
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
                const SectionHeader('이번 시즌 기록'),
                _StatsGrid(p.stats),
                if (p.profile?.description != null) ...[
                  const SectionHeader('소개'),
                  _Description(p.profile!.description!),
                ],
                const SectionHeader('최근 경기'),
                if (p.recentMatches.isEmpty)
                  const CardList(children: [EmptyView('최근 경기 정보가 없습니다')])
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
                      '프로필 정보 제공: ${p.profile!.source}',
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
    final info = <(IconData, String)>[
      (Icons.sports_soccer, positionLabel(p.position)),
      if (p.nationality != null) (Icons.flag_outlined, p.nationality!),
      if (p.dateOfBirth != null)
        (Icons.cake_outlined, '${formatApiDate(p.dateOfBirth!)} (${p.age}세)'),
      if (p.profile?.height != null) (Icons.height, p.profile!.height!),
      if (p.profile?.weight != null)
        (Icons.monitor_weight_outlined, p.profile!.weight!),
      if (p.profile?.birthPlace != null)
        (Icons.place_outlined, p.profile!.birthPlace!),
    ];

    return GradientHeader(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
                child: InitialAvatar(
                  name: p.name,
                  colorSeed: p.team?.id ?? p.id,
                  size: 96,
                  photoUrl: p.profile?.photo,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (p.shirtNumber != null)
                      Text(
                        '${p.shirtNumber}',
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          height: 1,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      p.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        height: 1.2,
                      ),
                    ),
                    if (p.team != null) ...[
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: () => TeamDetailScreen.open(context, p.team!.id),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: TeamCrest(p.team!, size: 20),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                p.team!.shortName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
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
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (icon, label) in info) HeaderChip(label, icon: icon),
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
      return const CardList(
        children: [
          MessageView(
            icon: Icons.query_stats,
            title: '기록 정보가 없어요',
            message: '사용 중인 API 플랜에서 제공하지 않을 수 있어요',
            compact: true,
          ),
        ],
      );
    }
    final items = <(String, int?, Color)>[
      ('출전', s.appearances, AppColors.purple),
      ('득점', s.goals, AppColors.accentDark),
      ('도움', s.assists, AppColors.championsLeague),
      ('출전 시간(분)', s.minutesPlayed, AppColors.purple),
      ('경고', s.yellowCards, AppColors.europaLeague),
      ('퇴장', s.redCards, AppColors.relegation),
    ].where((e) => e.$2 != null).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        padding: EdgeInsets.zero, // 상단 시스템 여백이 자동으로 붙는 것 방지
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.25,
        children: [
          for (final (label, value, color) in items)
            Card(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$value',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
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
                  _expanded ? '접기' : '더보기',
                  style: const TextStyle(
                    color: AppColors.purple,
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
