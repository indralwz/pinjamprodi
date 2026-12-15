import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../models/models.dart';

String resolveApiOrigin({
  required bool isWeb,
  required TargetPlatform platform,
  required Uri appUri,
  String configured = '',
}) {
  if (configured.isNotEmpty) return configured.replaceFirst(RegExp(r'/$'), '');
  if (isWeb && !['localhost', '127.0.0.1', '::1'].contains(appUri.host)) {
    return appUri.origin;
  }
  if (!isWeb && platform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000';
  }
  return 'http://127.0.0.1:8000';
}

class ApiFailure implements Exception {
  const ApiFailure(this.message, [this.status = 0]);
  final String message;
  final int status;
  @override
  String toString() => message;
}

abstract class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  final _storage = const FlutterSecureStorage();
  @override
  Future<String?> read() => _storage.read(key: 'pinjamprodi.session');
  @override
  Future<void> write(String token) =>
      _storage.write(key: 'pinjamprodi.session', value: token);
  @override
  Future<void> clear() => _storage.delete(key: 'pinjamprodi.session');
}

class Api {
  Api({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? defaultBase;
  final http.Client _client;
  final String baseUrl;
  String? token;
  VoidCallback? onUnauthorized;
  static String get defaultBase => resolveApiOrigin(
    isWeb: kIsWeb,
    platform: defaultTargetPlatform,
    appUri: Uri.base,
    configured: const String.fromEnvironment('API_BASE_URL'),
  );

  Future<dynamic> request(
    String method,
    String path, {
    Json? data,
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('$baseUrl/api$path').replace(queryParameters: query);
    final request = http.Request(method, uri);
    request.headers['Content-Type'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (data != null) request.body = jsonEncode(data);
    try {
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 90));
      final dynamic body = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode >= 400) {
        if (response.statusCode == 401 && token != null) onUnauthorized?.call();
        final detail = body is Map ? body['detail'] : null;
        final message = detail is String
            ? detail
            : detail is List && detail.isNotEmpty
            ? (detail.first as Map)['msg'].toString().replaceFirst(
                'Value error, ',
                '',
              )
            : 'Permintaan belum berhasil. Silakan coba lagi.';
        throw ApiFailure(message, response.statusCode);
      }
      return body;
    } on ApiFailure {
      rethrow;
    } on TimeoutException {
      throw const ApiFailure(
        'Server belum merespons. Periksa koneksi lalu coba kembali.',
      );
    } on http.ClientException {
      throw const ApiFailure(
        'Belum dapat terhubung ke PinjamProdi. Pastikan backend berjalan dan alamat server sesuai.',
      );
    } on FormatException {
      throw const ApiFailure(
        'Respons server tidak sesuai. Periksa alamat API.',
      );
    }
  }

  void close() => _client.close();
}
