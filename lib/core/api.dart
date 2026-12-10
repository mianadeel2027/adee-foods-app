import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  final Map<String, String> fieldErrors;

  ApiException(this.message, {this.status, this.fieldErrors = const {}});

  @override
  String toString() => message;
}

class ApiResult {
  final dynamic data;
  final Map<String, dynamic> meta;
  ApiResult(this.data, this.meta);

  Map<String, dynamic> get map =>
      data is Map<String, dynamic> ? data as Map<String, dynamic> : <String, dynamic>{};

  bool get hasNext => meta['hasNext'] == true;
}

/// Thin client for the Adee Foods REST API (envelope: success, message, data, meta).
class Api {
  Api._();
  static final Api instance = Api._();

  String? token;
  String sessionId = '';
  void Function()? onUnauthorized;

  static const _tokenKey = 'adee_token';
  static const _sessionKey = 'adee_session';

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString(_tokenKey);
    var sid = prefs.getString(_sessionKey);
    if (sid == null || sid.length < 16) {
      sid = randomId(32);
      await prefs.setString(_sessionKey, sid);
    }
    sessionId = sid;
  }

  Future<void> saveToken(String? value) async {
    token = value;
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, value);
    }
  }

  static String randomId(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rnd = Random.secure();
    return List.generate(length, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  Map<String, String> _headers({bool json = true}) {
    final h = <String, String>{
      'Accept': 'application/json',
      'x-session-id': sessionId,
    };
    if (json) h['Content-Type'] = 'application/json';
    if (token != null) h['Authorization'] = 'Bearer $token';
    return h;
  }

  Uri _uri(String path, Map<String, dynamic>? query) {
    final uri = Uri.parse('$kApiBase$path');
    if (query == null || query.isEmpty) return uri;
    final qp = <String, String>{};
    query.forEach((key, value) {
      if (value != null && value.toString().isNotEmpty) qp[key] = value.toString();
    });
    return qp.isEmpty ? uri : uri.replace(queryParameters: qp);
  }

  Future<ApiResult> get(String path, {Map<String, dynamic>? query}) =>
      _send('GET', path, query: query);

  Future<ApiResult> post(String path, {Object? body, Map<String, dynamic>? query}) =>
      _send('POST', path, body: body ?? <String, dynamic>{}, query: query);

  Future<ApiResult> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body ?? <String, dynamic>{});

  Future<ApiResult> put(String path, {Object? body}) =>
      _send('PUT', path, body: body ?? <String, dynamic>{});

  Future<ApiResult> delete(String path, {Object? body}) =>
      _send('DELETE', path, body: body);

  Future<ApiResult> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
  }) async {
    final uri = _uri(path, query);
    final headers = _headers();
    final encoded = body == null ? null : jsonEncode(body);
    http.Response res;
    try {
      final req = http.Request(method, uri);
      req.headers.addAll(headers);
      if (encoded != null) req.body = encoded;
      final streamed = await req.send().timeout(const Duration(seconds: 30));
      res = await http.Response.fromStream(streamed);
    } on SocketException {
      throw ApiException('Internet connection nahi hai. Connection check kar ke dobara koshish karein.');
    } on TimeoutException {
      throw ApiException('Server jawab nahi de raha. Thori der baad dobara koshish karein.');
    } on http.ClientException {
      throw ApiException('Server se rabta nahi ho saka. Dobara koshish karein.');
    } on HandshakeException {
      throw ApiException('Secure connection nahi ban saka.');
    }
    return _parse(res);
  }

  /// Uploads an image for the admin panel. [folder] is products, categories, banners, hero, brands, blog or misc.
  Future<String> uploadImage(String filePath, {String folder = 'products'}) async {
    final req = http.MultipartRequest('POST', _uri('/admin/uploads', null));
    req.headers.addAll(_headers(json: false));
    req.fields['folder'] = folder;
    req.files.add(await http.MultipartFile.fromPath('file', filePath));
    http.Response res;
    try {
      final streamed = await req.send().timeout(const Duration(seconds: 90));
      res = await http.Response.fromStream(streamed);
    } on SocketException {
      throw ApiException('Internet connection nahi hai.');
    } on TimeoutException {
      throw ApiException('Upload mein bahut waqt lag gaya. Chhoti photo try karein.');
    } on http.ClientException {
      throw ApiException('Upload nahi ho saka. Dobara koshish karein.');
    }
    final result = _parse(res);
    final url = result.map['url'];
    if (url is! String || url.isEmpty) {
      throw ApiException('Photo upload ka jawab samajh nahi aaya.');
    }
    return url;
  }

  ApiResult _parse(http.Response res) {
    dynamic decoded;
    try {
      final text = utf8.decode(res.bodyBytes);
      decoded = text.isEmpty ? null : jsonDecode(text);
    } catch (_) {
      decoded = null;
    }
    final ok = res.statusCode >= 200 && res.statusCode < 300;
    if (decoded is Map<String, dynamic>) {
      if (ok && decoded['success'] != false) {
        final meta = decoded['meta'];
        return ApiResult(decoded['data'], meta is Map<String, dynamic> ? meta : <String, dynamic>{});
      }
      final fields = <String, String>{};
      final errors = decoded['errors'];
      if (errors is Map) {
        errors.forEach((k, v) {
          if (v is String) {
            fields[k.toString()] = v;
          } else if (v is List && v.isNotEmpty) {
            fields[k.toString()] = v.first.toString();
          }
        });
      }
      var message = (decoded['message'] ?? 'Kuch ghalat ho gaya').toString();
      if (fields.isNotEmpty && (res.statusCode == 400 || res.statusCode == 422)) {
        message = fields.values.first;
      }
      if (res.statusCode == 401 && token != null) {
        onUnauthorized?.call();
      }
      throw ApiException(message, status: res.statusCode, fieldErrors: fields);
    }
    if (ok) return ApiResult(null, <String, dynamic>{});
    if (res.statusCode == 503 || res.statusCode == 502 || res.statusCode == 504) {
      throw ApiException('Server abhi masroof hai. Thori der baad dobara koshish karein.', status: res.statusCode);
    }
    throw ApiException('Server error (${res.statusCode}). Dobara koshish karein.', status: res.statusCode);
  }
}
