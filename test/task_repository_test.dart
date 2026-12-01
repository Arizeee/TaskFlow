import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/core/network/api_client.dart';
import 'package:taskflow/data/repositories/api_repositories.dart';

void main() {
  ApiClient client(void Function(RequestOptions, RequestInterceptorHandler) handle) {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: handle));
    return ApiClient(dio: dio);
  }

  test('all pages are loaded and bearer token is attached', () async {
    var requests = 0;
    final api = client((options, handler) {
      requests++;
      expect(options.headers['Authorization'], 'Bearer test-token');
      final page = options.queryParameters['page'];
      handler.resolve(Response(requestOptions: options, statusCode: 200, data: {
        'data': [{'id': page}], 'meta': {'last_page': 2},
      }));
    })..token = 'test-token';
    final rows = await api.all('/tasks');
    expect(rows.map((e) => e['id']), [1, 2]);
    expect(requests, 2);
  });

  test('401 clears active token and notifies auth', () async {
    final api = client((options, handler) {
      handler.reject(DioException(requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: options, statusCode: 401,
          data: {'message': 'Unauthenticated.'})));
    })..token = 'expired';
    var expired = false;
    api.onUnauthorized = () => expired = true;
    await expectLater(api.request('GET', '/user'), throwsA(isA<ApiException>()));
    expect(api.token, isNull);
    expect(expired, isTrue);
  });

  test('422 exposes field errors without clearing the token', () async {
    final api = client((options, handler) {
      handler.reject(DioException(requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: options, statusCode: 422, data: {
          'message': 'Validation failed', 'errors': {'title': ['Title required']},
        })));
    })..token = 'valid';
    await expectLater(api.request('POST', '/tasks'), throwsA(
      isA<ApiException>().having((e) => e.message, 'field message', 'Title required')));
    expect(api.token, 'valid');
  });

  test('API task preserves nullable deadline and in_progress status', () {
    final task = taskFromApi({
      'id': 8, 'title': 'Task', 'description': null, 'category_id': null,
      'priority': 'medium', 'deadline': null, 'start_date': '2026-11-23',
      'status': 'in_progress', 'created_at': '2026-11-23T00:00:00Z',
    });
    expect(task.hasDeadline, isFalse);
    expect(task.isDueOn(DateTime(2026, 11, 23)), isFalse);
    expect(task.isOverdue(DateTime(2026, 11, 23)), isFalse);
    expect(task.apiStatus, 'in_progress');
    expect(task.startDate, '2026-11-23');
    expect(task.copyWith(title: 'Changed').hasDeadline, isFalse);
  });

  test('late response from a previous session is rejected', () async {
    late RequestOptions request;
    late RequestInterceptorHandler response;
    final api = client((options, handler) { request = options; response = handler; })..token = 'old';
    final pending = api.request('GET', '/notes');
    await Future<void>.delayed(Duration.zero);
    api.token = 'new';
    final assertion = expectLater(pending, throwsA(isA<ApiException>()));
    response.resolve(Response(requestOptions: request, statusCode: 200, data: {'data': []}));
    await assertion;
  });
}
