import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'session.dart';
import 'i18n.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Node 서버와 통신하는 공통 클라이언트. 화면에서는 직접 쓰지 말고 service 를 통해 사용.
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (Session.token != null) 'Authorization': 'Bearer ${Session.token}',
  };

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${AppConfig.apiBaseUrl}$path').replace(queryParameters: query);

  Future<dynamic> get(String path, {Map<String, String>? query}) async =>
      _handle(
        await _send(() => _client.get(_uri(path, query), headers: _headers)),
      );

  Future<dynamic> post(String path, Map<String, dynamic> body) async => _handle(
    await _send(
      () => _client.post(_uri(path), headers: _headers, body: jsonEncode(body)),
    ),
  );

  Future<void> delete(String path) async =>
      _handle(await _send(() => _client.delete(_uri(path), headers: _headers)));

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(const Duration(seconds: 30));
    } catch (_) {
      throw ApiException(
        tr(
          '서버에 연결할 수 없습니다. 서버가 켜져 있는지 확인하세요.',
          'Cannot reach the server. Make sure it is running.',
        ),
      );
    }
  }

  dynamic _handle(http.Response res) {
    // 로그인 상태였는데 401 이면 토큰이 만료/무효 → 로그아웃
    if (res.statusCode == 401 && Session.token != null) {
      Session.onUnauthorized?.call();
    }
    final body = res.body.isEmpty
        ? null
        : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    final message = body is Map && body['error'] != null
        ? '${body['error']}'
        : tr('요청 실패 (${res.statusCode})', 'Request failed (${res.statusCode})');
    throw ApiException(message, statusCode: res.statusCode);
  }
}
