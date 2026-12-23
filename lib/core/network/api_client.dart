import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/network/api_response.dart';

class ApiClient {
  ApiClient(
    this._baseUrl,
    this._client, {
    this.timeout = const Duration(seconds: 15),
  });

  static const accountEmailTimeout = Duration(seconds: 75);

  final Uri _baseUrl;
  final http.Client _client;
  final Duration timeout;

  Future<ApiResponse<T>> request<T>(
    String method,
    String path, {
    required T Function(Object?) decodeData,
    String? accessToken,
    Map<String, Object?>? body,
    Map<String, String>? query,
    Duration? requestTimeout,
  }) async {
    final uri = _baseUrl.replace(
      queryParameters: query,
      pathSegments: [
        ..._baseUrl.pathSegments.where((segment) => segment.isNotEmpty),
        ...path.split('/').where((segment) => segment.isNotEmpty),
      ],
    );
    final request = http.Request(method, uri)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (accessToken != null) {
      request.headers['Authorization'] = 'Bearer $accessToken';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(requestTimeout ?? timeout);
    } on TimeoutException {
      throw const AppFailure('TIMEOUT');
    } on http.ClientException {
      throw const AppFailure('OFFLINE');
    } on IOException {
      throw const AppFailure('OFFLINE');
    }

    final status = response.statusCode;
    final ok = status >= 200 && status < 300;
    final ApiResponse<T> result;
    try {
      result = ApiResponse<T>.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
        (data) {
          if (!ok) throw const FormatException();
          return decodeData(data);
        },
      );
    } on FormatException {
      throw AppFailure(ok ? 'INVALID_RESPONSE' : 'HTTP_ERROR', status: status);
    } on TypeError {
      throw AppFailure(ok ? 'INVALID_RESPONSE' : 'HTTP_ERROR', status: status);
    }
    if (!ok || !result.success) {
      throw AppFailure(
        result.errorCode ?? 'HTTP_ERROR',
        status: status,
        fieldErrors: result.errors,
        traceId: result.traceId,
      );
    }
    return result;
  }
}
