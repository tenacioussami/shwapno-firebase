import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

import '../utils/constants.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  const ApiException(this.message, [this.status]);
  @override
  String toString() => message;
}

class ApiService {
  final http.Client client;
  String? token;
  final bool useFirebaseTokens;
  ApiService({http.Client? client})
    : useFirebaseTokens = client == null,
      client = client ?? http.Client();
  Future<dynamic> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    final request = http.Request(method, Uri.parse('${Config.apiUrl}/$path'));
    request.headers['Content-Type'] = 'application/json';
    final currentToken = useFirebaseTokens
        ? await FirebaseAuth.instance.currentUser?.getIdToken()
        : token;
    if (currentToken != null) {
      request.headers['Authorization'] = 'Bearer $currentToken';
    }
    if (body != null) request.body = jsonEncode(body);
    try {
      final response = await http.Response.fromStream(
        await client.send(request).timeout(const Duration(seconds: 45)),
      );
      final dynamic data = response.body.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode >= 400) {
        throw ApiException(_error(data), response.statusCode);
      }
      return data;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'The request took too long. Check your connection and retry.',
      );
    } on FormatException {
      throw const ApiException('The server returned an unexpected response.');
    } catch (_) {
      throw const ApiException(
        'Cannot connect to Shwapno. Check your connection and backend URL.',
      );
    }
  }

  String _error(dynamic data) {
    if (data is Map) {
      return data.entries
          .map(
            (e) =>
                '${e.key == 'detail' ? '' : '${e.key}: '}${e.value is List ? (e.value as List).join(' ') : e.value}',
          )
          .join('\n');
    }
    return data.toString();
  }
}
