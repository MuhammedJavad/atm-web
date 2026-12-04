import 'dart:async';

import 'package:http/http.dart' as http;

import 'api_json.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class AtmApi {
  AtmApi({
    required this.baseUrl,
    required this.client,
    this.token,
    this.onUnauthorized,
  });
  final String? Function()? token;
  final void Function()? onUnauthorized;
  final Uri baseUrl;
  final http.Client client;

  Future<Object?> request(
    String method,
    String path, {
    Map<String, Object?>? body,
    Map<String, String>? query,
  }) async {
    final base = baseUrl.toString().replaceFirst(RegExp(r'/$'), '');
    final uri = Uri.parse('$base/$path')
        .replace(queryParameters: query?.isEmpty == true ? null : query);
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';
    final accessToken = token?.call();
    if (accessToken != null) {
      request.headers['Authorization'] = 'Bearer $accessToken';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = ApiJson.encode(body);
    }
    try {
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 401 &&
          accessToken != null &&
          token?.call() == accessToken) {
        onUnauthorized?.call();
      }
      if (response.statusCode == 204) return null;
      Object? decoded;
      try {
        decoded = ApiJson.decode(response.body);
      } on FormatException {
        throw ApiException(
          'The API returned an unreadable response (${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }
      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('Unexpected API response.');
      }
      final success = decoded['is_success'] ?? decoded['isSuccess'];
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          success != true) {
        throw ApiException(
          decoded['message'] as String? ?? 'Request failed.',
          statusCode: response.statusCode,
        );
      }
      return decoded['data'];
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'The API took too long to respond. Please retry.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Could not reach the API. Check that the Go server is running.',
      );
    }
  }

  Future<Map<String, dynamic>> object(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    final value = await request(method, path, body: body);
    if (value is! Map<String, dynamic>) {
      throw const ApiException('Expected an object from the API.');
    }
    return value;
  }

  Future<List<Map<String, dynamic>>> list(
    String path, {
    Map<String, String>? query,
  }) async {
    final value = await request('GET', path, query: query);
    if (value is! List<dynamic>) {
      throw const ApiException('Expected a list from the API.');
    }
    return value.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }
}
