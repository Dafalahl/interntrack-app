import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_exception.dart';

class ApiResponse {
  const ApiResponse({required this.statusCode, required this.body});
  final int statusCode;
  final Map<String, dynamic> body;
}

class ApiClient {
  ApiClient({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
    this.onUnauthorized,
  }) : _http = client ?? http.Client();

  final String baseUrl;
  final http.Client _http;
  final Duration timeout;
  Future<void> Function()? onUnauthorized;
  String? token;

  Future<ApiResponse> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<ApiResponse> post(String path, [Map<String, dynamic>? body]) =>
      _send('POST', path, body: body);

  Future<ApiResponse> patch(String path, [Map<String, dynamic>? body]) =>
      _send('PATCH', path, body: body);

  Future<ApiResponse> delete(String path, [Map<String, dynamic>? body]) =>
      _send('DELETE', path, body: body);

  Future<ApiResponse> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse(
      '$baseUrl$path',
    ).replace(queryParameters: query?.isEmpty == true ? null : query);

    final req = http.Request(method, uri)
      ..headers['Accept'] = 'application/json'
      ..headers['Content-Type'] = 'application/json';

    if (token != null) {
      req.headers['Authorization'] = 'Bearer $token';
    }
    if (body != null) {
      req.body = jsonEncode(body);
    }

    final http.Response res;
    try {
      res = await http.Response.fromStream(await _http.send(req).timeout(timeout));
    } on TimeoutException {
      throw const NetworkException('Server tidak merespons (timeout).');
    } on http.ClientException {
      throw const NetworkException();
    } catch (e) {
      throw NetworkException('Koneksi gagal: $e');
    }

    return _decode(res);
  }

  Future<ApiResponse> _decode(http.Response res) async {
    Map<String, dynamic> jsonBody = {};
    if (res.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          jsonBody = decoded;
        }
      } catch (_) {
        // Biarkan jsonBody kosong jika server tidak mengembalikan JSON valid.
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return ApiResponse(statusCode: res.statusCode, body: jsonBody);
    }

    final msg = (jsonBody['message'] as String?) ?? 'Permintaan gagal (${res.statusCode}).';

    switch (res.statusCode) {
      case 401:
        if (token != null) {
          await onUnauthorized?.call();
        }
        throw UnauthorizedException(msg);
      case 403:
        throw ForbiddenException(msg);
      case 404:
        throw NotFoundException(msg);
      case 409:
        throw ConflictException(msg, errors: _parseErrors(jsonBody['errors']));
      case 422:
        throw ValidationException(msg, errors: _parseErrors(jsonBody['errors']));
      case 429:
        final retryAfter = int.tryParse(res.headers['retry-after'] ?? '');
        throw RateLimitException(msg, retryAfterSeconds: retryAfter);
      default:
        throw ServerException(msg);
    }
  }

  Map<String, List<String>> _parseErrors(dynamic raw) {
    if (raw is! Map) return const {};
    final result = <String, List<String>>{};
    raw.forEach((key, value) {
      if (value is List) {
        result[key.toString()] = value.map((e) => e.toString()).toList();
      } else if (value != null) {
        result[key.toString()] = [value.toString()];
      }
    });
    return result;
  }
}