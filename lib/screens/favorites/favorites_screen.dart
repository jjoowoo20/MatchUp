import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/favorite.dart';
import '../../models/team.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../services/favorites_service.dart';
import '../../widgets/async_view.dart';
import '../../widgets/section.dart';
import '../../widgets/team_crest.dart';
import '../auth/login_screen.dart';
import '../player/player_detail_screen.dart';
import '../team/team_detail_screen.dart';
import '../../core/i18n.dart';
import '../../core/names_ko.dart';

/// 즐겨찾기: 로그인 전에는 안내, 로그인 후에는 좋아하는 구단/선수 목록
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final user = auth.user;
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('즐겨찾기', 'Favorites')),
            actions: [
              const LangToggle(),
              if (user != null) _AccountMenu(user),
              if (user == null) const SizedBox(width: 12),
            ],
          ),
          body: user == null
              ? const _LoginPrompt()
              // 사용자가 바뀌면 목록을 새로 불러오도록 key 로 구분
              : _FavoritesList(key: ValueKey(user.id)),
        );
      },
    );
  }
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu(this.user);
  final User user;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.account_circle),
      onSelected: (v) async {
        if (v != 'logout') return;
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(tr('로그아웃', 'Log out')),
            content: Text(tr('로그아웃 하시겠습니까?', 'Do you want to log out?')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(tr('취소', 'Cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(tr('로그아웃', 'Log out')),
              ),
            ],
          ),
        );
        if (ok == true) await AuthService.instance.logout();
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: ListTile(
            title: Text(user.nickname),
            subtitle: Text(user.email),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(value: 'logout', child: Text(tr('로그아웃', 'Log out'))),
      ],
    );
  }
}

class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt();

  @override
  Widget build(BuildContext context) {
    return MessageView(
      icon: Icons.star_rounded,
      title: tr(
        '좋아하는 구단과 선수를 모아보세요',
        'Collect your favorite clubs and players',
      ),
      message: tr('로그인하면 즐겨찾기를 저장할 수 있어요', 'Log in to save favorites'),
      actionLabel: tr('로그인 / 회원가입', 'Log in / Sign up'),
      onAction: () => LoginScreen.open(context),
    );
  }
}

class _FavoritesList extends StatefulWidget {
  const _FavoritesList({super.key});

  @override
  State<_FavoritesList> createState() => _FavoritesListState();
}

class _FavoritesListState extends State<_FavoritesList> {
  final _service = FavoritesService();
  late Future<List<Favorite>> _future = _service.getAll();

  @override
  void initState() {
    super.initState();
    FavoritesService.changes.addListener(_reload);
  }

  @override
  void dispose() {
    FavoritesService.changes.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (mounted) setState(() => _future = _service.getAll());
  }

  Future<void> _remove(Favorite f) async {
    try {
      await _service.remove(f.type, f.targetId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('삭제 실패: $e', 'Failed to remove: $e'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AsyncView<List<Favorite>>(
      future: _future,
      onRetry: _reload,
      builder: (context, favorites) {
        if (favorites.isEmpty) {
          return EmptyView(
            tr(
              '아직 즐겨찾기가 없습니다.\n구단이나 선수 페이지에서 ☆ 를 눌러 추가하세요.',
              'No favorites yet.\nTap ☆ on a club or player page to add one.',
            ),
          );
        }
        final teams = favorites
            .where((f) => f.type == FavoriteType.team)
            .toList();
        final players = favorites
            .where((f) => f.type == FavoriteType.player)
            .toList();
        return RefreshIndicator(
          onRefresh: () async {
            _reload();
            await _future;
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              if (teams.isNotEmpty) ...[
                SectionHeader(
                  tr('구단 (${teams.length})', 'Clubs (${teams.length})'),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                ),
                SizedBox(
                  height: 128,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: teams.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, i) => _TeamFavoriteCard(
                      teams[i],
                      onRemove: () => _remove(teams[i]),
                    ),
                  ),
                ),
              ],
              if (players.isNotEmpty) ...[
                SectionHeader(
                  tr('선수 (${players.length})', 'Players (${players.length})'),
                ),
                CardList(
                  children: [
                    for (final f in players)
                      ListTile(
                        leading: InitialAvatar(
                          name: f.name,
                          colorSeed: f.targetId,
                          size: 46,
                          photoUrl: f.imageUrl,
                        ),
                        title: Text(
                          displayPlayerName(f.name),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        onTap: () =>
                            PlayerDetailScreen.open(context, f.targetId),
                        trailing: IconButton(
                          tooltip: tr('즐겨찾기 해제', 'Remove favorite'),
                          icon: const Icon(
                            Icons.star_rounded,
                            color: AppColors.gold,
                          ),
                          onPressed: () => _remove(f),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _TeamFavoriteCard extends StatelessWidget {
  const _TeamFavoriteCard(this.f, {required this.onRemove});

  final Favorite f;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final team = Team(
      id: f.targetId,
      name: f.name,
      shortName: f.name,
      crest: f.imageUrl,
    );
    return SizedBox(
      width: 112,
      child: Card(
        child: InkWell(
          onTap: () => TeamDetailScreen.open(context, f.targetId),
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TeamCrest(team, size: 48),
                      const SizedBox(height: 10),
                      Text(
                        displayTeamName(f.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  tooltip: tr('즐겨찾기 해제', 'Remove favorite'),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.star_rounded,
                    color: AppColors.gold,
                    size: 20,
                  ),
                  onPressed: onRemove,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
