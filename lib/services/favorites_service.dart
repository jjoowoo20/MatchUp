import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/favorite.dart';

/// 즐겨찾기 (Node 서버 -> MySQL). 로그인 필요.
class FavoritesService {
  FavoritesService({ApiClient? client}) : _api = client ?? ApiClient();

  final ApiClient _api;

  /// 즐겨찾기가 바뀔 때마다 값이 올라감 → 즐겨찾기 탭이 듣고 새로고침
  static final ValueNotifier<int> changes = ValueNotifier(0);

  Future<List<Favorite>> getAll() async {
    final data = await _api.get('/favorites') as List;
    return data
        .map((e) => Favorite.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> add(Favorite favorite) async {
    await _api.post('/favorites', favorite.toJson());
    changes.value++;
  }

  Future<void> remove(FavoriteType type, int targetId) async {
    await _api.delete('/favorites/${type.name}/$targetId');
    changes.value++;
  }
}
