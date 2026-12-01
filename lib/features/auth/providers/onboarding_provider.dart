import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether onboarding has been completed in this session.
/// (In-memory mock — will move to local storage in Phase 9/10.)
class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void complete() => state = true;
}

final onboardingProvider = NotifierProvider<OnboardingNotifier, bool>(
  OnboardingNotifier.new,
);
