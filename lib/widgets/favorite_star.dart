import 'package:flutter/material.dart';

import '../core/i18n.dart';
import '../core/names_ko.dart';
import '../core/theme.dart';
import '../models/favorite.dart';
import '../screens/auth/require_login.dart';
import '../services/auth_service.dart';
import '../services/favorites_service.dart';

/// 즐겨찾기 별. 이미 즐겨찾기한 것이면 노란색으로 채워지고, 누르면 추가하거나 해제한다
class FavoriteStar extends StatefulWidget {
  const FavoriteStar(this.favorite, {super.key, this.small = false});

  final Favorite favorite;

  /// 선수 카드 구석에 들어가는 작은 별
  final bool small;

  @override
  State<FavoriteStar> createState() => _FavoriteStarState();
}

class _FavoriteStarState extends State<FavoriteStar> {
  final _service = FavoritesService();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    FavoritesService.sync();
  }

  Future<void> _toggle() async {
    if (_busy) return;
    final f = widget.favorite;
    final wasOn = FavoritesService.isSaved(f.type, f.targetId);
    if (!await ensureLoggedIn(context) || !mounted) return;
    _busy = true;
    final messenger = ScaffoldMessenger.of(context);
    final name = f.type == FavoriteType.team
        ? displayTeamName(f.name)
        : displayPlayerName(f.name);
    void say(String text) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
    try {
      if (wasOn) {
        await _service.remove(f.type, f.targetId);
        say(tr('$name 즐겨찾기를 해제했어요', 'Removed $name from favorites'));
      } else {
        await _service.add(f);
        say(tr('$name 즐겨찾기에 추가했어요', 'Added $name to favorites'));
      }
    } catch (e) {
      say(tr('즐겨찾기 실패: $e', 'Failed to update favorites: $e'));
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      FavoritesService.saved,
      AuthService.instance,
    ]),
    builder: (context, _) {
      final on = FavoritesService.isSaved(
        widget.favorite.type,
        widget.favorite.targetId,
      );
      final label = on
          ? tr('즐겨찾기 해제', 'Remove favorite')
          : tr('즐겨찾기 추가', 'Add favorite');
      final icon = Icon(
        on ? Icons.star_rounded : Icons.star_border_rounded,
        color: on ? AppColors.gold : (widget.small ? AppColors.muted : null),
        size: widget.small ? 20 : null,
        semanticLabel: widget.small ? label : null,
      );
      return widget.small
          ? InkWell(
              onTap: _toggle,
              child: Padding(padding: const EdgeInsets.all(2), child: icon),
            )
          : IconButton(tooltip: label, icon: icon, onPressed: _toggle);
    },
  );
}
