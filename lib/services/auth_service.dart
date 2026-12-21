import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/api_client.dart';
import '../core/session.dart';
import '../models/user.dart';

/// 로그인 상태 관리. 화면에서는 ListenableBuilder(listenable: AuthService.instance) 로 구독.
class AuthService extends ChangeNotifier {
  AuthService._({FlutterSecureStorage? storage, ApiClient? api})
    : _storage = storage ?? const FlutterSecureStorage(),
      _api = api ?? ApiClient();

  static final AuthService instance = AuthService._();

  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';

  final FlutterSecureStorage _storage;
  final ApiClient _api;

  User? _user;
  User? get user => _user;
  bool get isLoggedIn => _user != null;

  /// 앱 시작 시: 저장된 토큰을 불러온다 (네트워크 없이 빠르게)
  Future<void> restore() async {
    Session.onUnauthorized = () => logout();
    try {
      final token = await _storage.read(key: _tokenKey);
      final userJson = await _storage.read(key: _userKey);
      if (token != null && userJson != null) {
        Session.token = token;
        _user = User.fromJson(jsonDecode(userJson) as Map<String, dynamic>);
        notifyListeners();
      }
    } catch (_) {
      // 저장소를 못 읽으면 로그아웃 상태로 시작
    }
  }

  /// 저장된 토큰이 아직 유효한지 서버에 확인 (만료됐으면 ApiClient 가 401 → logout)
  Future<void> verify() async {
    if (!isLoggedIn) return;
    try {
      final me = User.fromJson(
        await _api.get('/auth/me') as Map<String, dynamic>,
      );
      _user = me;
      await _storage.write(key: _userKey, value: jsonEncode(me.toJson()));
      notifyListeners();
    } catch (_) {
      // 서버에 연결 못 한 경우는 로그인 상태 유지
    }
  }

  Future<void> login({required String email, required String password}) async {
    final res = await _api.post('/auth/login', {
      'email': email,
      'password': password,
    });
    await _saveSession(res as Map<String, dynamic>);
  }

  Future<void> register({
    required String email,
    required String password,
    required String nickname,
  }) async {
    final res = await _api.post('/auth/register', {
      'email': email,
      'password': password,
      'nickname': nickname,
    });
    await _saveSession(res as Map<String, dynamic>);
  }

  Future<void> logout() async {
    Session.token = null;
    _user = null;
    notifyListeners();
    try {
      await _storage.delete(key: _tokenKey);
      await _storage.delete(key: _userKey);
    } catch (_) {}
  }

  Future<void> _saveSession(Map<String, dynamic> res) async {
    final token = res['token'] as String;
    final user = User.fromJson(res['user'] as Map<String, dynamic>);
    Session.token = token;
    _user = user;
    notifyListeners();
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userKey, value: jsonEncode(user.toJson()));
  }
}
