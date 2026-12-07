import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final Map<String, List<String>>? fieldErrors;

  ApiException({this.statusCode, required this.message, this.fieldErrors});

  bool get isNetworkError => statusCode == null;

  @override
  String toString() => message;
}

class ApiClient {
  final String baseUrl;
  final http.Client _httpClient;
  final Duration timeout;

  ApiClient({
    this.baseUrl =
        'https://happy-spirit-production-dc95e51a.up.railway.app/api/v1',
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 20),
  }) : _httpClient = httpClient ?? http.Client();

  Map<String, String> _buildHeaders({String? token, bool isJson = true}) {
    final headers = <String, String>{'Accept': 'application/json'};
    if (isJson) {
      headers['Content-Type'] = 'application/json';
    }
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Uri _buildUri(String path, {Map<String, String>? queryParameters}) {
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$cleanBase$cleanPath');
    if (queryParameters != null && queryParameters.isNotEmpty) {
      return uri.replace(
        queryParameters: {...uri.queryParameters, ...queryParameters},
      );
    }
    return uri;
  }

  dynamic _handleResponse(http.Response response) {
    final code = response.statusCode;
    dynamic decodedBody;

    if (response.body.isNotEmpty) {
      try {
        decodedBody = jsonDecode(response.body);
      } catch (_) {
        decodedBody = null;
      }
    }

    if (code >= 200 && code < 300) {
      return decodedBody;
    }

    String defaultMessage = 'Terjadi kesalahan pada server.';
    Map<String, List<String>>? parsedFieldErrors;

    if (decodedBody is Map<String, dynamic>) {
      if (decodedBody['message'] is String &&
          (decodedBody['message'] as String).trim().isNotEmpty) {
        defaultMessage = (decodedBody['message'] as String).trim();
      }

      if (decodedBody['errors'] is Map<String, dynamic>) {
        parsedFieldErrors = {};
        final errorsMap = decodedBody['errors'] as Map<String, dynamic>;
        errorsMap.forEach((key, value) {
          if (value is List) {
            parsedFieldErrors![key] = value.map((e) => e.toString()).toList();
          } else if (value != null) {
            parsedFieldErrors![key] = [value.toString()];
          }
        });
      }
    }

    switch (code) {
      case 401:
        throw ApiException(
          statusCode: 401,
          message: defaultMessage != 'Terjadi kesalahan pada server.'
              ? defaultMessage
              : 'Sesi berakhir atau belum login (401).',
          fieldErrors: parsedFieldErrors,
        );
      case 403:
        throw ApiException(
          statusCode: 403,
          message: defaultMessage != 'Terjadi kesalahan pada server.'
              ? defaultMessage
              : 'Anda tidak memiliki izin untuk aksi ini (403).',
          fieldErrors: parsedFieldErrors,
        );
      case 404:
        throw ApiException(
          statusCode: 404,
          message: defaultMessage != 'Terjadi kesalahan pada server.'
              ? defaultMessage
              : 'Data tidak ditemukan (404).',
          fieldErrors: parsedFieldErrors,
        );
      case 409:
        throw ApiException(
          statusCode: 409,
          message: defaultMessage != 'Terjadi kesalahan pada server.'
              ? defaultMessage
              : 'Terjadi konflik status data (409).',
          fieldErrors: parsedFieldErrors,
        );
      case 422:
        throw ApiException(
          statusCode: 422,
          message: defaultMessage != 'Terjadi kesalahan pada server.'
              ? defaultMessage
              : 'Data input belum valid (422).',
          fieldErrors: parsedFieldErrors,
        );
      default:
        if (code >= 500) {
          throw ApiException(
            statusCode: code,
            message: defaultMessage != 'Terjadi kesalahan pada server.'
                ? '$defaultMessage ($code)'
                : 'Server sedang bermasalah ($code). Coba beberapa saat lagi.',
            fieldErrors: parsedFieldErrors,
          );
        }
        throw ApiException(
          statusCode: code,
          message: '$defaultMessage (Kode $code)',
          fieldErrors: parsedFieldErrors,
        );
    }
  }

  Never _rethrowNetworkError(Object error, {String timeoutLabel = 'Koneksi'}) {
    if (error is ApiException) {
      throw error;
    }
    if (error is TimeoutException) {
      throw ApiException(
        message:
            '$timeoutLabel terlalu lama (timeout ${timeout.inSeconds} detik).',
      );
    }
    if (error is http.ClientException) {
      throw ApiException(
        message: 'Tidak ada koneksi internet atau server tidak terjangkau.',
      );
    }
    final raw = error.toString().toLowerCase();
    if (raw.contains('socketexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('connection refused') ||
        raw.contains('network is unreachable') ||
        raw.contains('xmlhttprequest')) {
      throw ApiException(
        message: 'Tidak ada koneksi internet atau server tidak terjangkau.',
      );
    }
    throw ApiException(message: 'Gagal memproses permintaan: $error');
  }

  Future<dynamic> get(
    String path, {
    String? token,
    Map<String, String>? queryParameters,
  }) async {
    try {
      final response = await _httpClient
          .get(
            _buildUri(path, queryParameters: queryParameters),
            headers: _buildHeaders(token: token, isJson: false),
          )
          .timeout(timeout);
      return _handleResponse(response);
    } catch (e) {
      _rethrowNetworkError(e);
    }
  }

  Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    try {
      final response = await _httpClient
          .post(
            _buildUri(path),
            headers: _buildHeaders(token: token, isJson: true),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(timeout);
      return _handleResponse(response);
    } catch (e) {
      _rethrowNetworkError(e);
    }
  }

  Future<dynamic> patch(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    try {
      final response = await _httpClient
          .patch(
            _buildUri(path),
            headers: _buildHeaders(token: token, isJson: true),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(timeout);
      return _handleResponse(response);
    } catch (e) {
      _rethrowNetworkError(e);
    }
  }

  Future<dynamic> delete(String path, {String? token}) async {
    try {
      final response = await _httpClient
          .delete(
            _buildUri(path),
            headers: _buildHeaders(token: token, isJson: false),
          )
          .timeout(timeout);
      return _handleResponse(response);
    } catch (e) {
      _rethrowNetworkError(e);
    }
  }

  Future<dynamic> postMultipart(
    String path, {
    required Map<String, String> fields,
    String? fileField,
    Uint8List? fileBytes,
    String? fileName,
    String? token,
  }) async {
    try {
      final request = http.MultipartRequest('POST', _buildUri(path));
      request.headers['Accept'] = 'application/json';
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.fields.addAll(fields);

      if (fileField != null &&
          fileField.isNotEmpty &&
          fileBytes != null &&
          fileBytes.isNotEmpty) {
        final safeName = (fileName != null && fileName.trim().isNotEmpty)
            ? fileName.trim()
            : 'complaint_photo.jpg';
        request.files.add(
          http.MultipartFile.fromBytes(fileField, fileBytes, filename: safeName),
        );
      }

      final streamedResponse = await _httpClient.send(request).timeout(
        const Duration(seconds: 30),
      );
      final response = await http.Response.fromStream(streamedResponse);
      return _handleResponse(response);
    } catch (e) {
      _rethrowNetworkError(e, timeoutLabel: 'Upload');
    }
  }
}
