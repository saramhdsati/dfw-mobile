import 'dart:convert';
import 'package:http/http.dart' as http;
import '../app_state.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class DfwApiBase {
  final AppState state;

  DfwApiBase(this.state);

  Map<String, String> headers() {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Accept-Language': state.lang,
    };
    if (state.token != null && state.token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer ${state.token}';
    }
    return headers;
  }

  Uri buildUri(String path, [Map<String, String?>? params]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('${state.apiBaseUrl}$cleanPath');
    if (params == null || params.isEmpty) return uri;
    final filtered = <String, String>{};
    params.forEach((k, v) {
      if (v != null && v.isNotEmpty) filtered[k] = v;
    });
    return uri.replace(queryParameters: filtered.isEmpty ? null : filtered);
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, String?>? params,
    Map<String, dynamic>? payload,
  }) async {
    final uri = buildUri(path, params);
    final reqHeaders = {
      ...headers(),
      if (payload != null) 'Content-Type': 'application/json',
    };
    final encoded = payload != null ? jsonEncode(payload) : null;
    late http.Response res;
    switch (method) {
      case 'GET':
        res = await http.get(uri, headers: reqHeaders).timeout(const Duration(seconds: 15));
        break;
      case 'POST':
        res = await http.post(uri, headers: reqHeaders, body: encoded).timeout(const Duration(seconds: 15));
        break;
      case 'PUT':
        res = await http.put(uri, headers: reqHeaders, body: encoded).timeout(const Duration(seconds: 15));
        break;
      case 'PATCH':
        res = await http.patch(uri, headers: reqHeaders, body: encoded).timeout(const Duration(seconds: 15));
        break;
      case 'DELETE':
        res = await http.delete(uri, headers: reqHeaders, body: encoded).timeout(const Duration(seconds: 15));
        break;
      default:
        throw ApiException('Unsupported HTTP method $method');
    }
    return parseResponse(res);
  }

  Future<Map<String, dynamic>> sendMultipart(
    String path, {
    required Map<String, String> fields,
    Map<String, String>? singleFiles,
    Map<String, List<String>>? multiFiles,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final req = http.MultipartRequest('POST', buildUri(path));
    req.headers.addAll(headers());
    req.fields.addAll(fields);

    if (singleFiles != null) {
      for (final entry in singleFiles.entries) {
        if (entry.value.isNotEmpty) {
          req.files.add(await http.MultipartFile.fromPath(entry.key, entry.value));
        }
      }
    }
    if (multiFiles != null) {
      for (final entry in multiFiles.entries) {
        for (final filePath in entry.value) {
          if (filePath.isNotEmpty) {
            req.files.add(await http.MultipartFile.fromPath(entry.key, filePath));
          }
        }
      }
    }

    final streamed = await req.send().timeout(timeout);
    final res = await http.Response.fromStream(streamed);
    return parseResponse(res);
  }

  Map<String, dynamic> parseResponse(http.Response res) {
    final body = _decode(res.body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      String msg = body['message']?.toString() ?? 'Request failed (${res.statusCode})';
      if (body['errors'] is Map && (body['errors'] as Map).isNotEmpty) {
        final first = (body['errors'] as Map).values.first;
        if (first is List && first.isNotEmpty) msg = first.first.toString();
      }
      throw ApiException(msg, res.statusCode);
    }
    return body;
  }

  Map<String, dynamic> _decode(String raw) {
    if (raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : {'data': decoded};
    } catch (_) {
      return {};
    }
  }
}
