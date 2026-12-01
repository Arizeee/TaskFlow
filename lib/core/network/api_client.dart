import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.status});
  final String message;
  final int? status;
  @override
  String toString() => message;
}

/// Web tokens stay in memory, never in localStorage.
class ApiClient {
  ApiClient({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: const String.fromEnvironment(
                'API_BASE_URL',
                defaultValue: 'http://127.0.0.1:8000/api',
              ),
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 40),
              headers: {'Accept': 'application/json'},
            ),
          );
  final Dio _dio;
  String? token;
  void Function()? onUnauthorized;

  /// Local Laravel URLs must use the same reachable host as the API
  /// (for example, 10.0.2.2 on an Android emulator).
  String resolveMediaUrl(String url) {
    final base = Uri.parse(_dio.options.baseUrl);
    final media = base.resolve(url);
    const localHosts = {'localhost', '127.0.0.1', '::1'};
    if (!localHosts.contains(media.host)) return media.toString();
    return media
        .replace(scheme: base.scheme, host: base.host, port: base.port)
        .toString();
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? query,
  }) => _send(method, path, data: data, query: query);

  Future<Map<String, dynamic>> uploadPhoto(
    List<int> bytes,
    String filename,
  ) async {
    final response = await _send(
      'POST',
      '/profile/photo',
      data: FormData.fromMap({
        'photo': MultipartFile.fromBytes(bytes, filename: filename),
      }),
    );
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? query,
  }) async {
    final sentToken = token;
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: data,
        queryParameters: query,
        options: Options(
          method: method,
          headers: {
            if (sentToken != null) 'Authorization': 'Bearer $sentToken',
          },
        ),
      );
      if (sentToken != token) {
        throw const ApiException('Sesi berubah. Silakan coba kembali.');
      }
      if (response.data is! Map) {
        throw const ApiException('Format respons server tidak sesuai.');
      }
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401 && sentToken != null && sentToken == token) {
        token = null;
        onUnauthorized?.call();
      }
      final body = error.response?.data;
      var message = status == null
          ? 'Tidak dapat menghubungi API. Periksa Laravel, alamat API, dan CORS.'
          : 'Permintaan gagal (HTTP $status).';
      if (body is Map) {
        final errors = body['errors'];
        if (errors is Map) {
          message = errors.values
              .expand((e) => e is List ? e : [e])
              .map((e) => e.toString())
              .join('\n');
        } else if (body['message'] is String) {
          message = body['message'] as String;
        }
      }
      throw ApiException(message, status: status);
    }
  }

  Future<Map<String, dynamic>> object(
    String method,
    String path, {
    Map<String, dynamic>? data,
  }) async {
    final body = await request(method, path, data: data);
    return Map<String, dynamic>.from(body['data'] as Map);
  }

  Future<List<Map<String, dynamic>>> all(String path) async {
    final result = <Map<String, dynamic>>[];
    var page = 1;
    while (true) {
      final body = await request(
        'GET',
        path,
        query: {'page': page, 'per_page': 100},
      );
      result.addAll(
        (body['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      final meta = body['meta'];
      if (meta is! Map || page >= (meta['last_page'] as num).toInt()) break;
      page++;
    }
    return result;
  }
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());
