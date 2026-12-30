import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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
    http.MultipartFile? file,
    Map<String, String>? formFields,
    String? recordVersion,
  }) async {
    final uri = _baseUrl.replace(
      queryParameters: query,
      pathSegments: [
        ..._baseUrl.pathSegments.where((segment) => segment.isNotEmpty),
        ...path.split('/').where((segment) => segment.isNotEmpty),
      ],
    );
    final http.BaseRequest request = file == null
        ? http.Request(method, uri)
        : (http.MultipartRequest(method, uri)
            ..files.add(file)
            ..fields.addAll(formFields ?? const {}));

    request
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (accessToken != null) {
      request.headers['Authorization'] = 'Bearer $accessToken';
    }
    if (recordVersion != null) {
      request.headers['X-Record-Version'] = recordVersion;
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      (request as http.Request).body = jsonEncode(body);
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

  Future<Uint8List> downloadImage(String path, {required String accessToken}) =>
      _download(path, accessToken, 'image/webp', false);

  Future<Uint8List> downloadDocument(
    String path, {
    required String accessToken,
    required String contentType,
  }) {
    if (contentType != 'image/webp' && contentType != 'application/pdf') {
      throw const AppFailure('INVALID_RESPONSE');
    }
    return _download(path, accessToken, contentType, true);
  }

  Future<Uint8List> _download(
    String path,
    String accessToken,
    String contentType,
    bool attachment,
  ) async {
    final uri = _baseUrl.replace(
      pathSegments: [
        ..._baseUrl.pathSegments.where((s) => s.isNotEmpty),
        ...path.split('/').where((s) => s.isNotEmpty),
      ],
    );

    final request = http.Request('GET', uri)
      ..followRedirects = false
      ..headers['Authorization'] = 'Bearer $accessToken'
      ..headers['Accept'] = contentType;

    try {
      return await (() async {
        final response = await _client.send(request);

        if (response.statusCode != 200) {
          await response.stream.listen(null).cancel();
          throw AppFailure(
            response.statusCode == 404
                ? (attachment
                      ? 'PET_DOCUMENT_NOT_FOUND'
                      : 'PET_PHOTO_NOT_FOUND')
                : 'HTTP_ERROR',
            status: response.statusCode,
          );
        }

        final type = response.headers['content-type']
            ?.split(';')
            .first
            .trim()
            .toLowerCase();

        if (type != contentType ||
            (attachment &&
                response.headers['content-disposition']
                        ?.split(';')
                        .first
                        .trim()
                        .toLowerCase() !=
                    'attachment')) {
          await response.stream.listen(null).cancel();
          throw const AppFailure('INVALID_RESPONSE');
        }

        const maxBytes = 5 * 1024 * 1024;
        final bytes = BytesBuilder(copy: false);

        await for (final chunk in response.stream) {
          if (bytes.length + chunk.length > maxBytes) {
            throw const AppFailure('INVALID_RESPONSE');
          }
          bytes.add(chunk);
        }

        if (bytes.length == 0) {
          throw const AppFailure('INVALID_RESPONSE');
        }

        return bytes.takeBytes();
      })().timeout(timeout);
    } on TimeoutException {
      throw const AppFailure('TIMEOUT');
    } on http.ClientException {
      throw const AppFailure('OFFLINE');
    } on IOException {
      throw const AppFailure('OFFLINE');
    }
  }
}
