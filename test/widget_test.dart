import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:taskflow/core/network/api_client.dart';
import 'package:taskflow/features/auth/providers/auth_provider.dart';
import 'package:taskflow/features/auth/screens/login_screen.dart';
import 'package:taskflow/features/tasks/providers/tasks_providers.dart';
import 'package:taskflow/data/repositories/category_catalog.dart';

class FixtureApi extends ApiClient {
  final calls = <String>[];
  bool rejectLogin = false;
  @override
  Future<Map<String, dynamic>> request(String method, String path,
      {Map<String, dynamic>? data, Map<String, dynamic>? query}) async {
    calls.add('$method $path');
    if (path == '/login') {
      if (rejectLogin) throw const ApiException('Email or password is incorrect.', status: 401);
      return {'data': {'access_token': 'fixture-token'}};
    }
    if (path == '/user') return {'data': {'id': 2, 'name': 'Second', 'email': 'second@example.com'}};
    if (path == '/categories') return {'data': [{'id': 9, 'name': 'Personal', 'color': '#123456'}]};
    if (path == '/tasks') return {'data': [], 'meta': {'last_page': 1}};
    if (path == '/logout') return {'data': null};
    throw StateError('Unexpected request $method $path');
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(CategoryCatalog.clear);

  testWidgets('login requires email and password rather than demo entry', (tester) async {
    final api = FixtureApi();
    await tester.pumpWidget(ProviderScope(overrides: [apiClientProvider.overrideWithValue(api)],
      child: const MaterialApp(home: LoginScreen())));
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(api.calls, isEmpty);
    expect(find.text('Masukkan password'), findsOneWidget);
  });

  testWidgets('failed login displays the backend message', (tester) async {
    final api = FixtureApi()..rejectLogin = true;
    await tester.pumpWidget(ProviderScope(overrides: [apiClientProvider.overrideWithValue(api)],
      child: const MaterialApp(home: LoginScreen())));
    await tester.enterText(find.byType(TextFormField).at(0), 'second@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong-password');
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Email or password is incorrect.'), findsOneWidget);
  });

  test('login loads server identity and categories, logout clears session', () async {
    final api = FixtureApi();
    final container = ProviderContainer(overrides: [apiClientProvider.overrideWithValue(api)]);
    addTearDown(container.dispose);
    await container.read(authProvider.notifier).signIn(email: 'second@example.com', password: 'test-password');
    expect(container.read(authProvider)?.id, '2');
    expect(api.token, 'fixture-token');
    expect(CategoryCatalog.byId('9').name, 'Personal');
    await container.read(authProvider.notifier).signOut();
    expect(container.read(authProvider), isNull);
    expect(api.token, isNull);
    expect(CategoryCatalog.all.length, 1);
    expect(await container.read(tasksProvider.future), isEmpty);
    expect(api.calls, contains('POST /logout'));
  });
}
