import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/providers/onboarding_provider.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/onboarding_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/habits/screens/habit_form_screen.dart';
import '../../features/habits/screens/habits_screen.dart';
import '../../features/notes/screens/note_form_screen.dart';
import '../../features/notes/screens/notes_screen.dart';
import '../../features/schedule/screens/schedule_form_screen.dart';
import '../../features/schedule/screens/schedule_screen.dart';
import '../../features/tasks/screens/task_form_screen.dart';
import '../../features/tasks/screens/tasks_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/upcoming/screens/upcoming_screen.dart';
import 'main_shell.dart';
import '../../features/ai_planner/screens/ai_planner_screen.dart';

/// Root navigator for pushing full-screen routes (auth flow, detail screens).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

/// Route paths — single source of truth used with `context.go() / context.push()`.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  // Main tabs (protected by the session guard).
  static const String home = '/home';
  static const String tasks = '/tasks';
  static const String schedule = '/schedule';
  static const String notes = '/notes';
  static const String habits = '/habits';
  static const String profile = '/profile';

  // Full-screen planning view (pushed above the shell).
  static const String upcoming = '/upcoming';
  static const String aiPlanner = '/ai-planner';

  // Full-screen task / schedule / note / habit form routes (pushed above the shell).
  static const String newTask = '/tasks/new';
  static const String editTask = '/tasks/:id/edit';
  static const String newSchedule = '/schedule/new';
  static const String editSchedule = '/schedule/:id/edit';
  static const String newNote = '/notes/new';
  static const String editNote = '/notes/:id/edit';
  static const String newHabit = '/habits/new';
  static const String editHabit = '/habits/:id/edit';

  /// Concrete location for editing the task with [id].
  static String editTaskPath(String id) => '/tasks/$id/edit';

  /// Concrete location for editing the schedule entry with [id].
  static String editSchedulePath(String id) => '/schedule/$id/edit';

  /// Concrete location for editing the note with [id].
  static String editNotePath(String id) => '/notes/$id/edit';

  /// Concrete location for editing the habit with [id].
  static String editHabitPath(String id) => '/habits/$id/edit';

  static const List<String> _protected = [
    home,
    tasks,
    schedule,
    notes,
    habits,
    profile,
    upcoming,
    aiPlanner,
  ];

  /// True when [location] requires a signed-in user — including
  /// sub-paths of the protected roots (e.g. /tasks/new).
  static bool isProtected(String location) =>
      _protected.any((p) => location == p || location.startsWith('$p/'));
}

/// GoRouter configuration.
///
/// Auth flow: splash → onboarding (first run) → login → main shell
/// (mock session). `ref.listen` refreshes the router when the auth state
/// changes, so signing out from any tab returns to login automatically.
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final location = state.matchedLocation;
      // Splash routes itself after the brand delay.
      if (location == AppRoutes.splash) return null;

      final onboardingDone = ref.read(onboardingProvider);
      final user = ref.read(authProvider);
      final onAuthFlow =
          location == AppRoutes.login ||
          location == AppRoutes.register ||
          location == AppRoutes.forgotPassword;

      // First run: force onboarding before anything else.
      if (!onboardingDone && location != AppRoutes.onboarding) {
        return AppRoutes.onboarding;
      }
      // Once seen: no way back into onboarding.
      if (onboardingDone && location == AppRoutes.onboarding) {
        return AppRoutes.login;
      }

      // Session guard: auth screens when signed in → home, protected tabs
      // when signed out → login.
      if (user != null && onAuthFlow) return AppRoutes.home;
      if (user == null && AppRoutes.isProtected(location)) {
        return AppRoutes.login;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.aiPlanner,
        builder: (context, state) => const AiPlannerScreen(),
      ),
      GoRoute(
        path: '/ai-planner/new',
        builder: (context, state) => const AiPlanGenerateScreen(),
      ),
      GoRoute(
        path: '/ai-planner/:id',
        builder: (context, state) =>
            AiPlanDetailScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) {
          // Keyed by prefill so a fresh State (and controller) is created
          // when registration hands over the email — Flutter would otherwise
          // retain the previous screen state on the same route.
          final email = state.extra as String?;
          return LoginScreen(
            key: ValueKey('login-$email'),
            prefilledEmail: email,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      // ── Full-screen task form (pushed over the shell) ─────────────────────
      GoRoute(
        path: AppRoutes.newTask,
        name: 'task-new',
        builder: (context, state) => TaskFormScreen(
          initialDeadline: state.uri.queryParameters['deadline'],
        ),
      ),
      GoRoute(
        path: AppRoutes.editTask,
        name: 'task-edit',
        builder: (context, state) =>
            TaskFormScreen(taskId: state.pathParameters['id']),
      ),
      // ── Full-screen schedule form (pushed over the shell) ──────────────────
      GoRoute(
        path: AppRoutes.newSchedule,
        name: 'schedule-new',
        builder: (context, state) => const ScheduleFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.editSchedule,
        name: 'schedule-edit',
        builder: (context, state) =>
            ScheduleFormScreen(entryId: state.pathParameters['id']),
      ),
      // ── Full-screen note form (pushed over the shell) ─────────────────────
      GoRoute(
        path: AppRoutes.newNote,
        name: 'note-new',
        builder: (context, state) => const NoteFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.editNote,
        name: 'note-edit',
        builder: (context, state) =>
            NoteFormScreen(noteId: state.pathParameters['id']),
      ),
      // ── Full-screen habit form (pushed over the shell) ─────────────────────
      GoRoute(
        path: AppRoutes.newHabit,
        name: 'habit-new',
        builder: (context, state) => const HabitFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.editHabit,
        name: 'habit-edit',
        builder: (context, state) =>
            HabitFormScreen(habitId: state.pathParameters['id']),
      ),
      // ── Full-screen upcoming planning view (pushed over the shell) ────────
      GoRoute(
        path: AppRoutes.upcoming,
        name: 'upcoming',
        builder: (context, state) => const UpcomingScreen(),
      ),
      // ── Main app shell ────────────────────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: 'home',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.tasks,
                name: 'tasks',
                builder: (context, state) => const TasksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.schedule,
                name: 'schedule',
                builder: (context, state) => const ScheduleScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.notes,
                name: 'notes',
                builder: (context, state) => const NotesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.habits,
                name: 'habits',
                builder: (context, state) => const HabitsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                name: 'profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  // Re-evaluate redirects whenever the auth state changes
  // (sign out → automatically back to /login).
  ref.listen(authProvider, (_, _) => router.refresh());

  return router;
});
