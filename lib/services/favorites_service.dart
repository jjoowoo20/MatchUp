import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/favorite.dart';
import 'auth_service.dart';

/// 즐겨찾기 (Node 서버 -> MySQL). 로그인 필요.
class FavoritesService {
  FavoritesService({ApiClient? client}) : _api = client ?? ApiClient();

  final ApiClient _api;

  /// 즐겨찾기가 바뀔 때마다 값이 올라감 → 즐겨찾기 탭이 듣고 새로고침
  static final ValueNotifier<int> changes = ValueNotifier(0);

  /// 지금 로그인한 사람이 즐겨찾기한 것. 별 버튼이 듣고 색을 바꾼다
  static final ValueNotifier<Set<(FavoriteType, int)>> saved = ValueNotifier(
    const {},
  );
  static int? _savedUser; // saved 가 누구 것인지

  static bool isSaved(FavoriteType type, int targetId) {
    final user = AuthService.instance.user;
    return user != null &&
        user.id == _savedUser &&
        saved.value.contains((type, targetId));
  }

  static Future<void>? _syncing;

  /// 별이 화면에 나올 때: 이 사람의 즐겨찾기를 아직 모르면 한 번만 받아 온다
  static Future<void> sync() async {
    final user = AuthService.instance.user;
    if (user == null || user.id == _savedUser) return;
    try {
      await (_syncing ??= FavoritesService().getAll());
    } catch (_) {
      // 못 받으면 빈 별로 두고, 다음 화면에서 다시 받는다
    } finally {
      _syncing = null;
    }
  }

  static void _setSaved(Set<(FavoriteType, int)> value, int? userId) {
    _savedUser = userId;
    saved.value = value;
  }

  Future<List<Favorite>> getAll() async {
    final userId = AuthService.instance.user?.id;
    final data = await _api.get('/favorites') as List;
    final list = data
        .map((e) => Favorite.fromJson(e as Map<String, dynamic>))
        .toList();
    // 받는 동안 다른 사람으로 바뀌었으면 버린다
    if (userId != null && userId == AuthService.instance.user?.id) {
      _setSaved({for (final f in list) (f.type, f.targetId)}, userId);
    }
    return list;
  }

  /// 누르자마자 별을 바꾸고, 서버에 저장하지 못하면 되돌린다
  Future<void> _change(
    (FavoriteType, int) key,
    bool on,
    Future<void> Function() send,
  ) async {
    final userId = AuthService.instance.user?.id;
    if (userId != _savedUser) await sync();
    void show(bool on) {
      if (userId == null || userId != _savedUser) return;
      _setSaved({
        for (final k in saved.value)
          if (k != key) k,
        if (on) key,
      }, userId);
    }

    show(on);
    try {
      await send();
    } catch (_) {
      show(!on);
      rethrow;
    }
    changes.value++;
    await sync(); // 앞에서 목록을 못 받았으면 이제 받는다
  }

  Future<void> add(Favorite favorite) => _change(
    (favorite.type, favorite.targetId),
    true,
    () => _api.post('/favorites', favorite.toJson()),
  );

  Future<void> remove(FavoriteType type, int targetId) => _change(
    (type, targetId),
    false,
    () => _api.delete('/favorites/${type.name}/$targetId'),
  );
}
