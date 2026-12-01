import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/data_revision.dart';
import '../../auth/providers/auth_provider.dart';

final dashboardApiProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final user = ref.watch(authProvider);
  ref.watch(dataRevisionProvider);
  if (user == null) return {};
  return ref.watch(apiClientProvider).object('GET', '/dashboard');
});
