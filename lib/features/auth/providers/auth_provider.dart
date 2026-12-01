import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../data/repositories/category_catalog.dart';
import '../models/user.dart';

class AuthNotifier extends Notifier<User?> {
  @override
  User? build() {
    ref.read(apiClientProvider).onUnauthorized = () {
      CategoryCatalog.clear();
      state = null;
    };
    return null;
  }

  Future<void> _accept(Map<String, dynamic> data) async {
    final api = ref.read(apiClientProvider);
    api.token = data['access_token'] as String;
    try {
      // The profile endpoint includes the photo URL as well as account data.
      final profile = await api.object('GET', '/profile');
      CategoryCatalog.load(await api.all('/categories'));
      state = User.fromJson(profile);
    } catch (_) {
      try {
        await api.request('POST', '/logout');
      } catch (_) {
        /* expire remotely */
      }
      api.token = null;
      CategoryCatalog.clear();
      rethrow;
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    final data = await ref
        .read(apiClientProvider)
        .object(
          'POST',
          '/login',
          data: {
            'email': email.trim(),
            'password': password,
            'device_name': 'TaskFlow Web',
          },
        );
    await _accept(data);
    return true;
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final data = await ref
        .read(apiClientProvider)
        .object(
          'POST',
          '/register',
          data: {
            'name': name.trim(),
            'email': email.trim(),
            'password': password,
            'password_confirmation': password,
            'device_name': 'TaskFlow Web',
          },
        );
    await _accept(data);
    return true;
  }

  Future<void> signOut() async {
    await ref.read(apiClientProvider).request('POST', '/logout');
    ref.read(apiClientProvider).token = null;
    CategoryCatalog.clear();
    state = null;
  }

  Future<void> requestPasswordReset({required String email}) async {
    throw const ApiException('Reset password belum tersedia.');
  }

  Future<void> updateName(String name) async {
    final user = state;
    if (user == null) return;
    final profile = await ref
        .read(apiClientProvider)
        .object(
          'PUT',
          '/profile',
          data: {'name': name.trim(), 'email': user.email},
        );
    applyProfile(profile);
  }

  void applyProfile(Map<String, dynamic> profile) {
    final user = User.fromJson(profile);
    if (state?.id == user.id) state = user;
  }

  void clearSession() {
    ref.read(apiClientProvider).token = null;
    CategoryCatalog.clear();
    state = null;
  }
}

final authProvider = NotifierProvider<AuthNotifier, User?>(AuthNotifier.new);
