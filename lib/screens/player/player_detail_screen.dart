import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/countries_ko.dart';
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
import 'player_sections.dart';

/// 선수 상세: 시즌 기록 + 클럽 경력 + 대표팀 + 프로필 + 수상 + 소개 + 다음/최근 경기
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
  late Future<PlayerDetail> _future = _load();

  /// 바로 되는 정보로 화면을 먼저 열고, 늦는 정보(소개, 등번호 등)는 뒤에서 받아 채운다
  Future<PlayerDetail> _load() async {
    final first = await _football.getPlayer(widget.playerId, fast: true);
    if (first.partial) _loadRest();
    return first;
  }

  Future<void> _loadRest() async {
    try {
      final full = await _football.getPlayer(widget.playerId);
      // SynchronousFuture 라서 로딩 표시 없이 내용만 바뀐다
      if (mounted) setState(() => _future = SynchronousFuture(full));
    } catch (_) {
      // 먼저 받은 정보는 이미 보이고 있다
    }
  }

  Future<void> _addFavorite(PlayerDetail p) async {
    if (!await ensureLoggedIn(context) || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _favorites.add(
        Favorite(type: FavoriteType.player, targetId: p.id, name: p.name),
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

  /// 아래 기록이 어느 리그 것인지. 다른 리그를 보다가 들어온 선수도 있다
  static String _league(PlayerDetail p) => League.values
      .firstWhere(
        (l) => l.code == p.stats?.league,
        orElse: () => LeagueState.current.value,
      )
      .label;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PlayerDetail>(
      future: _future,
      builder: (context, snap) {
        final p = snap.data;
        return Scaffold(
          extendBodyBehindAppBar: p != null,
          appBar: AppBar(
            // 맨 위에서는 투명, 내리면 내용과 겹치지 않게 배경색
            backgroundColor: p == null
                ? null
                : WidgetStateColor.resolveWith(
                    (s) => s.contains(WidgetState.scrolledUnder)
                        ? AppColors.background
                        : Colors.transparent,
                  ),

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
            onRetry: () => setState(() => _future = _load()),
            builder: (context, p) => ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _Header(p),
                SectionHeader(
                  tr('이번 시즌 ${_league(p)} 기록', 'This season · ${_league(p)}'),
                ),
                _StatsGrid(p.stats),
                if (p.competitions.length > 1) ...[
                  SectionHeader(tr('대회별 기록', 'By competition')),
                  CompetitionTable(p.competitions),
                ],
                if (p.career.isNotEmpty) ...[
                  SectionHeader(tr('클럽 경력', 'Club career')),
                  CareerTimeline(p.career),
                ],
                if (p.national.isNotEmpty) ...[
                  SectionHeader(tr('대표팀 경력', 'International career')),
                  CareerTimeline(p.national),
                ],
                if (p.career.length > 1 || p.national.isNotEmpty)
                  _Note(
                    tr(
                      '경력의 경기·골 수는 위키백과 기준이라 최근 경기가 빠져 있을 수 있어요 (클럽은 리그 경기만)',
                      'Career totals come from Wikipedia (league matches only for clubs) and may lag behind',
                    ),
                  ),
                if (_profileRows(p) case final rows when rows.isNotEmpty) ...[
                  SectionHeader(tr('프로필', 'Profile')),
                  InfoRows(rows),
                ],
                if (p.awards.isNotEmpty) ...[
                  SectionHeader(tr('수상', 'Awards')),
                  InfoRows([for (final a in p.awards) (a.year ?? '-', a.name)]),
                ],
                if (p.profile?.description != null) ...[
                  SectionHeader(tr('소개', 'About')),
                  _Description(p.profile!.description!),
                ],
                if (p.upcomingMatches.isNotEmpty) ...[
                  SectionHeader(tr('소속팀 다음 경기', 'Upcoming team matches')),
                  CardList(
                    children: [
                      for (final m in p.upcomingMatches)
                        MatchTile(m, showDate: true),
                    ],
                  ),
                ],
                SectionHeader(tr('소속팀 최근 경기', 'Recent team matches')),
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
                  _Note(
                    tr(
                      '프로필 정보 제공: ${p.profile!.source}',
                      'Profile data: ${p.profile!.source}',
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

List<(String, String)> _profileRows(PlayerDetail p) {
  final x = p.profile;
  final foot = switch (x?.foot) {
    'Left' => tr('왼발', 'Left'),
    'Right' => tr('오른발', 'Right'),
    'Both' => tr('양발', 'Both'),
    _ => null,
  };
  return [
    if (!I18n.isEn && p.displayName != p.name) ('영문 이름', p.name),
    if (p.position != null)
      (tr('포지션', 'Position'), positionDetail(p.position!)),
    if (p.shirtNumber != null) (tr('등번호', 'Shirt number'), '${p.shirtNumber}'),
    if (foot != null) (tr('주발', 'Preferred foot'), foot),
    if (x?.birthPlace != null) (tr('출생지', 'Birthplace'), x!.birthPlace!),
    if (x?.weight != null) (tr('몸무게', 'Weight'), x!.weight!),
    if (p.contractUntil != null)
      (tr('계약 만료', 'Contract until'), p.contractUntil!.replaceAll('-', '.')),
    if (x?.signing != null) (tr('이적료', 'Transfer fee'), x!.signing!),
  ];
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 11, color: AppColors.muted),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header(this.p);
  final PlayerDetail p;

  @override
  Widget build(BuildContext context) {
    final pos = positionLabel(p.position);
    final info = <(IconData, String)>[
      if (p.nationality != null)
        (Icons.flag_outlined, displayCountry(p.nationality!)),
      if (p.dateOfBirth != null)
        (
          Icons.cake_outlined,
          tr(
            '${formatApiDate(p.dateOfBirth!)} (${p.age}세)',
            '${formatApiDate(p.dateOfBirth!)} (age ${p.age})',
          ),
        ),
      if (p.profile?.height != null) (Icons.height, p.profile!.height!),
    ];
    final dob = p.dateOfBirth == null ? null : formatApiDate(p.dateOfBirth!);

    return GradientHeader(
      photo: p.photo,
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
                      p.displayName,
                      style: AppText.hud(24).copyWith(height: 1.15),
                    ),
                    if (p.team != null) ...[
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () => TeamDetailScreen.open(context, p.team!.id),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                          decoration: ShapeDecoration(
                            color: AppColors.glass,
                            shape: pill(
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
                    HeaderChip(
                      label,
                      icon: icon,
                      image: icon == Icons.flag_outlined ? p.flag : null,
                    ),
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
                  style: TextStyle(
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
