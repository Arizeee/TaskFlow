import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/providers/auth_provider.dart';

/// Greeting + today's date + avatar with the sign-out menu.
class GreetingHeader extends ConsumerWidget {
  const GreetingHeader({super.key});

  String _greetingForHour(int hour) {
    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  void _signOut(BuildContext context, WidgetRef ref) {
    final messenger = ScaffoldMessenger.of(context);
    ref.read(authProvider.notifier).signOut();
    // The router listens to auth state and sends the user to /login.
    messenger.showSnackBar(
      const SnackBar(content: Text('You have been signed out.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final name = user?.name ?? 'there';
    final now = DateTime.now();
    final initial = name.trim().isEmpty
        ? 'T'
        : name.trim().characters.first.toUpperCase();
    final photoUrl = user?.photoUrl;
    final avatarFallback = Center(
      child: Text(
        initial,
        style: AppTextStyles.titleMedium.copyWith(color: AppColors.primaryDark),
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greetingForHour(now.hour),
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(name, style: AppTextStyles.headlineLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                DateFormat('EEEE, MMMM d').format(now),
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        PopupMenuButton<String>(
          key: const Key('dashboard-user-menu'),
          tooltip: 'Account menu',
          shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
          onSelected: (value) {
            if (value == 'signout') _signOut(context, ref);
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'signout',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.logout_rounded, size: 18, color: AppColors.danger),
                  SizedBox(width: AppSpacing.sm),
                  Text('Sign out'),
                ],
              ),
            ),
          ],
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: ClipOval(
              child: photoUrl == null
                  ? avatarFallback
                  : Image.network(
                      ref.read(apiClientProvider).resolveMediaUrl(photoUrl),
                      key: ValueKey(photoUrl),
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                      errorBuilder: (_, _, _) => Tooltip(
                        message: 'Foto profil tidak dapat dimuat',
                        child: avatarFallback,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
