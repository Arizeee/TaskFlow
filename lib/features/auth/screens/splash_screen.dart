import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/opening_art.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2400), _navigateNext);
  }

  void _navigateNext() {
    if (!mounted) return;
    final user = ref.read(authProvider);
    final seenOnboarding = ref.read(onboardingProvider);
    context.go(
      user != null
          ? AppRoutes.home
          : seenOnboarding
          ? AppRoutes.login
          : AppRoutes.onboarding,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: AppColors.midnight,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.4, -0.45),
            radius: 1.25,
            colors: [AppColors.ocean, AppColors.midnight],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 28,
                      ),
                      child: Column(
                        children: [
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: TaskFlowWordmark(light: true),
                          ),
                          const Spacer(),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: reducedMotion ? 1 : 0, end: 1),
                            duration: reducedMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 800),
                            curve: Curves.easeOutCubic,
                            builder: (_, value, child) => Opacity(
                              opacity: value,
                              child: Transform.translate(
                                offset: Offset(0, 18 * (1 - value)),
                                child: child,
                              ),
                            ),
                            child: Column(
                              children: [
                                const SizedBox(height: 32),
                                SizedBox(
                                  width: 270,
                                  height: constraints.maxHeight < 650
                                      ? 190
                                      : 270,
                                  child: const OpeningArt(
                                    asset: 'assets/lottie/taskflow_tasks.json',
                                    label: 'Animasi kartu tugas TaskFlow',
                                  ),
                                ),
                                const SizedBox(height: 24),
                                const Text(
                                  'Lebih terarah.\nLebih berarti.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 36,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1.3,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Ruang untuk rencana dan langkah kecilmu.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 1.6,
                                    color: AppColors.primaryLight,
                                  ),
                                ),
                                const SizedBox(height: 32),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: AppColors.mint,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 9),
                              const Text(
                                'SATU HARI, SATU LANGKAH',
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 2,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryLight,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
