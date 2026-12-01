import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/opening_art.dart';

class _Slide {
  const _Slide(
    this.eyebrow,
    this.title,
    this.description,
    this.asset,
    this.caption,
    this.icon,
    this.accent,
    this.chips,
  );
  final String eyebrow, title, description, asset, caption;
  final IconData icon;
  final Color accent;
  final List<String> chips;
}

const _slides = [
  _Slide(
    '01 / FOKUS',
    'Beri ruang untuk\nyang penting.',
    'Satukan tugas, tentukan prioritas, dan mulai dari satu hal yang ingin kamu selesaikan hari ini.',
    'assets/lottie/taskflow_tasks.json',
    'Satu tempat untuk semua rencana',
    Icons.checklist_rounded,
    AppColors.primary,
    ['Tugas', 'Prioritas', 'Catatan'],
  ),
  _Slide(
    '02 / RENCANA',
    'Hari yang teratur.\nPikiran lebih lega.',
    'Susun agenda dan lihat deadline dalam satu kalender. Temukan ritme yang pas untuk harimu.',
    'assets/lottie/taskflow_calendar.json',
    'Lihat harimu dengan lebih jelas',
    Icons.calendar_month_rounded,
    Color(0xFF0D9488),
    ['Kalender', 'Agenda', 'Deadline'],
  ),
  _Slide(
    '03 / KONSISTENSI',
    'Langkah kecil.\nPerubahan besar.',
    'Bangun kebiasaan yang kamu pilih sendiri. Catat progres dan rayakan setiap langkah yang kamu ambil.',
    'assets/lottie/taskflow_habits.json',
    'Progres dimulai dari hari ini',
    Icons.auto_awesome_rounded,
    Color(0xFF7C3AED),
    ['Kebiasaan', 'Check-in', 'Streak'],
  ),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  int _index = 0;
  bool _moving = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _finish() {
    ref.read(onboardingProvider.notifier).complete();
    context.go(AppRoutes.login);
  }

  Future<void> _next() async {
    if (_moving) return;
    if (_index == _slides.length - 1) {
      _finish();
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(_index + 1);
      return;
    }
    setState(() => _moving = true);
    try {
      await _pages.nextPage(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOutCubic,
      );
    } finally {
      if (mounted) setState(() => _moving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1160),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 16, 8),
                  child: Row(
                    children: [
                      const TaskFlowWordmark(),
                      const Spacer(),
                      TextButton(
                        onPressed: _finish,
                        child: const Text('Lewati'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: _slides.length,
                    onPageChanged: (index) => setState(() => _index = index),
                    itemBuilder: (_, index) => _SlideView(
                      slide: _slides[index],
                      active: _index == index,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(
                            label:
                                'Halaman ${_index + 1} dari ${_slides.length}',
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < _slides.length; i++)
                                  AnimatedContainer(
                                    duration: reduced
                                        ? Duration.zero
                                        : const Duration(milliseconds: 250),
                                    width: _index == i ? 28 : 7,
                                    height: 7,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _index == i
                                          ? _slides[_index].accent
                                          : AppColors.border,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _moving ? null : _next,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size.fromHeight(56),
                                backgroundColor: AppColors.midnight,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      _index == 2
                                          ? 'Mulai perjalananmu'
                                          : 'Lanjutkan',
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide, required this.active});
  final _Slide slide;
  final bool active;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final wide = size.maxWidth >= 800;
      final art = _ArtPanel(slide: slide, active: active);
      final copy = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: wide
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Text(
            slide.eyebrow,
            style: TextStyle(
              color: slide.accent,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            slide.title,
            textAlign: wide ? TextAlign.left : TextAlign.center,
            style: TextStyle(
              fontSize: wide ? 44 : 32,
              height: 1.15,
              letterSpacing: -1.2,
              fontWeight: FontWeight.w800,
              color: AppColors.midnight,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            slide.description,
            textAlign: wide ? TextAlign.left : TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              height: 1.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: wide ? WrapAlignment.start : WrapAlignment.center,
            children: [
              for (final chip in slide.chips)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: slide.accent.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    chip,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: slide.accent,
                    ),
                  ),
                ),
            ],
          ),
        ],
      );
      return SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: wide ? 32 : 24, vertical: 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (size.maxHeight - 40)
                .clamp(0, double.infinity)
                .toDouble(),
          ),
          child: wide
              ? Row(
                  children: [
                    Expanded(child: SizedBox(height: 420, child: art)),
                    const SizedBox(width: 64),
                    Expanded(child: copy),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: (size.maxHeight * 0.47)
                          .clamp(180.0, 310.0)
                          .toDouble(),
                      child: art,
                    ),
                    const SizedBox(height: 28),
                    copy,
                  ],
                ),
        ),
      );
    },
  );
}

class _ArtPanel extends StatelessWidget {
  const _ArtPanel({required this.slide, required this.active});
  final _Slide slide;
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [slide.accent.withValues(alpha: 0.10), AppColors.openingCanvas],
      ),
      borderRadius: BorderRadius.circular(32),
      border: Border.all(color: slide.accent.withValues(alpha: 0.08)),
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          top: 20,
          right: 20,
          child: Icon(
            Icons.add_rounded,
            size: 20,
            color: slide.accent.withValues(alpha: 0.3),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 42),
          child: OpeningArt(
            asset: slide.asset,
            label: slide.caption,
            fallback: slide.icon,
            active: active,
          ),
        ),
        Positioned(
          bottom: 18,
          left: 16,
          right: 16,
          child: Text(
            slide.caption,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: slide.accent,
            ),
          ),
        ),
      ],
    ),
  );
}
