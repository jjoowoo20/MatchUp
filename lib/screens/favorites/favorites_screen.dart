import 'package:flutter/material.dart';

import '../../models/favorite.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../services/favorites_service.dart';
import '../../widgets/async_view.dart';
import '../auth/login_screen.dart';
import '../player/player_detail_screen.dart';
import '../team/team_detail_screen.dart';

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
            title: const Text('즐겨찾기'),
            actions: [if (user != null) _AccountMenu(user)],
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
            title: const Text('로그아웃'),
            content: const Text('로그아웃 하시겠습니까?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('취소'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('로그아웃'),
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
        const PopupMenuItem(value: 'logout', child: Text('로그아웃')),
      ],
    );
  }
}

class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star_outline, size: 56),
            const SizedBox(height: 12),
            const Text(
              '로그인하면 좋아하는 구단과 선수를\n저장하고 모아볼 수 있어요.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => LoginScreen.open(context),
              child: const Text('로그인 / 회원가입'),
            ),
          ],
        ),
      ),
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('삭제 실패: $e')));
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
          return const EmptyView('아직 즐겨찾기가 없습니다.\n구단이나 선수 페이지에서 ☆ 를 눌러 추가하세요.');
        }
        final teams = favorites.where((f) => f.type == FavoriteType.team);
        final players = favorites.where((f) => f.type == FavoriteType.player);
        return RefreshIndicator(
          onRefresh: () async {
            _reload();
            await _future;
          },
          child: ListView(
            children: [
              if (teams.isNotEmpty) const ListTile(title: Text('구단')),
              for (final f in teams)
                ListTile(
                  leading: const Icon(Icons.shield_outlined),
                  title: Text(f.name),
                  onTap: () => TeamDetailScreen.open(context, f.targetId),
                  trailing: IconButton(
                    tooltip: '즐겨찾기 해제',
                    icon: const Icon(Icons.star),
                    onPressed: () => _remove(f),
                  ),
                ),
              if (players.isNotEmpty) const ListTile(title: Text('선수')),
              for (final f in players)
                ListTile(
                  leading: CircleAvatar(
                    foregroundImage: f.imageUrl != null
                        ? NetworkImage(f.imageUrl!)
                        : null,
                    child: const Icon(Icons.person_outline),
                  ),
                  title: Text(f.name),
                  onTap: () => PlayerDetailScreen.open(context, f.targetId),
                  trailing: IconButton(
                    tooltip: '즐겨찾기 해제',
                    icon: const Icon(Icons.star),
                    onPressed: () => _remove(f),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
