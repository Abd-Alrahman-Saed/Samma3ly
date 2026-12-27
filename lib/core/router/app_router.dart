import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quran_mobile/core/widgets/app_shell.dart';
import 'package:quran_mobile/core/widgets/student_shell.dart';
import 'package:quran_mobile/domain/entities/online/recitation_draft.dart';
import 'package:quran_mobile/features/online/assignments/screens/student_assignments_screen.dart';
import 'package:quran_mobile/features/online/assignments/screens/teacher_assignments_screen.dart';
import 'package:quran_mobile/features/online/auth/screens/online_onboarding_screen.dart';
import 'package:quran_mobile/features/online/auth/screens/student_shell_screens.dart';
import 'package:quran_mobile/features/online/badges/screens/student_portfolio_screen.dart';
import 'package:quran_mobile/features/online/evaluation/screens/teacher_evaluation_screen.dart';
import 'package:quran_mobile/features/online/evaluation/screens/teacher_live_evaluation_screen.dart';
import 'package:quran_mobile/features/online/leaderboard/screens/leaderboard_screen.dart';
import 'package:quran_mobile/features/online/notifications/screens/notifications_screen.dart';
import 'package:quran_mobile/features/online/notifications/screens/smart_notification_settings_screen.dart';
import 'package:quran_mobile/features/online/recording/screens/student_recorder_screen.dart';
import 'package:quran_mobile/features/online/relationships/screens/teacher_online_students_screen.dart';
import 'package:quran_mobile/features/online/settings/operator_health_screen.dart';
import 'package:quran_mobile/features/online/submissions/screens/student_evaluation_detail_screen.dart';
import 'package:quran_mobile/features/online/submissions/screens/student_submissions_screen.dart';
import 'package:quran_mobile/features/online/submissions/screens/submission_summary_screen.dart';
import 'package:quran_mobile/features/online/teacher_inbox/screens/teacher_inbox_screen.dart';
import 'package:quran_mobile/online_providers.dart';
import 'package:quran_mobile/features/auth/screens/setup_screen.dart';
import 'package:quran_mobile/features/onboarding/data/tutorial_store.dart';
import 'package:quran_mobile/features/onboarding/screens/onboarding_screen.dart';
import 'package:quran_mobile/features/onboarding/screens/tutorial_screen.dart';
import 'package:quran_mobile/features/dashboard/screens/dashboard_screen.dart';
import 'package:quran_mobile/features/students/screens/student_list_screen.dart';
import 'package:quran_mobile/features/students/screens/student_details_screen.dart';
import 'package:quran_mobile/features/students/screens/student_create_screen.dart';
import 'package:quran_mobile/features/sessions/screens/session_list_screen.dart';
import 'package:quran_mobile/features/sessions/screens/session_create_screen.dart';
import 'package:quran_mobile/features/schedules/screens/schedule_list_screen.dart';
import 'package:quran_mobile/features/goals/screens/goal_list_screen.dart';
import 'package:quran_mobile/features/groups/screens/group_list_screen.dart';
import 'package:quran_mobile/features/groups/screens/group_create_screen.dart';
import 'package:quran_mobile/features/groups/screens/group_detail_screen.dart';
import 'package:quran_mobile/features/groups/screens/group_live_session_screen.dart';
import 'package:quran_mobile/features/groups/screens/group_student_recitation_screen.dart';
import 'package:quran_mobile/features/calendar/screens/weekly_calendar_screen.dart';
import 'package:quran_mobile/features/more/screens/more_screen.dart';
import 'package:quran_mobile/features/memorization/screens/memorization_screen.dart';
import 'package:quran_mobile/features/memorization/screens/review_queue_screen.dart';
import 'package:quran_mobile/features/memorization/screens/juz_progress_screen.dart';
import 'package:quran_mobile/features/memorization/screens/juz_quarters_screen.dart';
import 'package:quran_mobile/features/reports/screens/reports_screen.dart';
import 'package:quran_mobile/features/settings/screens/settings_screen.dart';

final goRouterProvider = Provider<GoRouter>((ref) {
  final onlineAuthAsync = ref.watch(onlineAuthProvider);
  final onlineProfile = onlineAuthAsync.valueOrNull;
  final isOnlineHydrating = onlineAuthAsync.isLoading;
  final appMode = ref.watch(appModeProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final location = state.matchedLocation;

      // Wait briefly while initial cold-start session hydration resolves.
      if (isOnlineHydrating && onlineProfile == null) {
        return null;
      }

      // Account-required entry: unauthenticated users always route to /setup
      // regardless of any residual local Drift teacher data.
      if (onlineProfile == null) {
        return location == '/setup' ? null : '/setup';
      }

      // Authenticated users without a role must finish online onboarding first.
      if (!onlineProfile.hasAnyRole) {
        return location == '/online/onboarding' ? null : '/online/onboarding';
      }

      final prefersStudentHome =
          (onlineProfile.isStudent && !onlineProfile.isTeacher) ||
              (onlineProfile.hasDualRole && appMode == AppMode.onlineStudent);

      if (location == '/setup') {
        return prefersStudentHome ? '/student' : '/';
      }

      // Shared screens, open to every role. A route missing here sends
      // student-only accounts back to /student.
      if (location == '/onboarding' ||
          location == '/online/onboarding' ||
          location == '/online/notifications' ||
          location == '/online/notification-settings' ||
          location == '/online/leaderboard') {
        return null;
      }

      if (location == '/online/operator-health') {
        if (!onlineProfile.isOperator) {
          return onlineProfile.isTeacher ? '/' : '/student';
        }
        return null;
      }

      if (location == TutorialRole.student.path) {
        return onlineProfile.isStudent ? null : '/';
      }
      if (location == TutorialRole.teacher.path) {
        return onlineProfile.isTeacher ? null : '/student';
      }

      if (location == '/student' || location.startsWith('/student/')) {
        if (!onlineProfile.isStudent) return '/';
        // Only the home screens lead to the tutorial, so links from
        // notifications still open their target.
        if (location == '/student' &&
            TutorialStore.shouldShow(TutorialRole.student, onlineProfile.id)) {
          return TutorialRole.student.path;
        }
        return null;
      }

      if (location.startsWith('/online/teacher')) {
        return onlineProfile.isTeacher ? null : '/student';
      }

      // Student-only accounts cannot access teacher shell routes.
      if (!onlineProfile.isTeacher) {
        return '/student';
      }

      if (location == '/' &&
          appMode == AppMode.onlineStudent &&
          onlineProfile.isStudent) {
        return '/student';
      }

      if (location == '/' &&
          TutorialStore.shouldShow(TutorialRole.teacher, onlineProfile.id)) {
        return TutorialRole.teacher.path;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/setup',
        name: 'setup',
        builder: (_, __) => const SetupScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (_, state) => OnboardingScreen(
          nextRoute: state.uri.queryParameters['next'] ?? 'dashboard',
          tutorialRoles: {
            if (onlineProfile?.isStudent ?? false) TutorialRole.student,
            if (onlineProfile?.isTeacher ?? false) TutorialRole.teacher,
          },
        ),
      ),
      for (final role in TutorialRole.values)
        GoRoute(
          path: role.path,
          name: '${role.name}Tutorial',
          builder: (_, __) => TutorialScreen(
            role: role,
            userId: onlineProfile?.id ?? '',
          ),
        ),
      GoRoute(
        path: '/online/onboarding',
        name: 'onlineOnboarding',
        builder: (_, __) => const OnlineOnboardingScreen(),
      ),
      GoRoute(
        path: '/online/teacher/students',
        name: 'onlineTeacherStudents',
        builder: (_, __) => const TeacherOnlineStudentsScreen(),
      ),
      GoRoute(
        path: '/online/teacher/assignments',
        name: 'onlineTeacherAssignments',
        builder: (_, __) => const TeacherAssignmentsScreen(),
      ),
      GoRoute(
        path: '/online/teacher/live-evaluation',
        name: 'onlineTeacherLiveEvaluation',
        builder: (_, __) => TeacherLiveEvaluationScreen(
          onPublished: (sub, eval) => ref
              .read(onlineSessionSyncServiceProvider)
              .syncPublishedEvaluation(submission: sub, evaluation: eval),
        ),
      ),
      GoRoute(
        path: '/online/teacher/submissions/:id',
        name: 'onlineTeacherSubmissionEval',
        builder: (_, state) => TeacherEvaluationScreen(
          submissionId: state.pathParameters['id']!,
          onPublished: (sub, eval) => ref
              .read(onlineSessionSyncServiceProvider)
              .syncPublishedEvaluation(submission: sub, evaluation: eval),
        ),
      ),
      GoRoute(
        path: '/online/notifications',
        name: 'onlineNotifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/online/notification-settings',
        name: 'onlineNotificationSettings',
        builder: (_, __) => const SmartNotificationSettingsScreen(),
      ),
      GoRoute(
        path: '/online/leaderboard',
        name: 'onlineLeaderboard',
        builder: (_, __) => const LeaderboardScreen(),
      ),
      GoRoute(
        path: '/student/portfolio',
        name: 'studentPortfolio',
        builder: (_, __) => const StudentPortfolioScreen(),
      ),
      GoRoute(
        path: '/online/operator-health',
        name: 'onlineOperatorHealth',
        builder: (_, __) => const OperatorHealthScreen(),
      ),
      ShellRoute(
        builder: (_, state, child) =>
            StudentShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: '/student',
            name: 'studentHome',
            builder: (_, __) => const StudentHomePlaceholderScreen(),
          ),
          GoRoute(
            path: '/student/assignments',
            name: 'studentAssignments',
            builder: (_, __) => const StudentAssignmentsScreen(),
          ),
          GoRoute(
            path: '/student/record',
            name: 'studentRecord',
            builder: (_, state) {
              final args = state.extra is StudentRecordArgs
                  ? state.extra as StudentRecordArgs
                  : null;
              return StudentRecorderScreen(args: args);
            },
          ),
          GoRoute(
            path: '/student/submit-summary',
            name: 'studentSubmitSummary',
            builder: (_, state) {
              if (state.extra is! RecitationDraft) {
                return const StudentSubmissionsScreen();
              }
              return SubmissionSummaryScreen(
                draft: state.extra as RecitationDraft,
              );
            },
          ),
          GoRoute(
            path: '/student/submissions',
            name: 'studentSubmissions',
            builder: (_, __) => const StudentSubmissionsScreen(),
            routes: [
              GoRoute(
                path: ':id',
                name: 'studentSubmissionDetail',
                builder: (_, state) => StudentEvaluationDetailScreen(
                  submissionId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/student/profile',
            name: 'studentProfile',
            builder: (_, __) => const StudentProfileScreen(),
          ),
        ],
      ),
      ShellRoute(
        builder: (_, state, child) => AppShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: '/',
            name: 'dashboard',
            builder: (_, __) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/online/teacher/inbox',
            name: 'onlineTeacherInbox',
            builder: (_, __) => const TeacherInboxScreen(),
          ),
          GoRoute(
            path: '/students',
            name: 'students',
            builder: (_, __) => const StudentListScreen(),
            routes: [
              GoRoute(
                path: 'create',
                name: 'studentCreate',
                builder: (_, __) => const StudentCreateScreen(),
              ),
              GoRoute(
                path: ':id',
                name: 'studentDetails',
                builder: (_, state) => StudentDetailsScreen(
                  studentId: int.parse(state.pathParameters['id']!),
                ),
                routes: [
                  GoRoute(
                    path: 'edit',
                    name: 'studentEdit',
                    builder: (_, state) => StudentCreateScreen(
                      studentId: int.parse(state.pathParameters['id']!),
                    ),
                  ),
                  GoRoute(
                    path: 'sessions/create',
                    name: 'sessionCreate',
                    builder: (_, state) => SessionCreateScreen(
                      studentId: int.parse(state.pathParameters['id']!),
                    ),
                  ),
                  GoRoute(
                    path: 'memorization',
                    name: 'memorization',
                    builder: (_, state) => MemorizationScreen(
                      studentId: int.parse(state.pathParameters['id']!),
                    ),
                  ),
                  GoRoute(
                    path: 'juz-progress',
                    name: 'juzProgress',
                    builder: (_, state) => JuzProgressScreen(
                      studentId: int.parse(state.pathParameters['id']!),
                    ),
                    routes: [
                      GoRoute(
                        path: 'juz/:juzNumber',
                        name: 'juzQuarters',
                        builder: (_, state) => JuzQuartersScreen(
                          studentId: int.parse(state.pathParameters['id']!),
                          juzNumber: int.parse(state.pathParameters['juzNumber']!),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/sessions',
            name: 'sessionsList',
            builder: (_, __) => const SessionListScreen(),
            routes: [
              GoRoute(
                path: 'create',
                name: 'sessionCreateStandalone',
                builder: (_, __) => const SessionCreateScreen(),
              ),
              GoRoute(
                path: ':id',
                name: 'sessionEdit',
                builder: (_, state) => SessionCreateScreen(
                  sessionId: int.parse(state.pathParameters['id']!),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/schedules',
            name: 'schedulesList',
            builder: (_, __) => const ScheduleListScreen(),
          ),
          GoRoute(
            path: '/groups',
            name: 'groupsList',
            builder: (_, __) => const GroupListScreen(),
            routes: [
              GoRoute(
                path: 'create',
                name: 'groupCreate',
                builder: (_, __) => const GroupCreateScreen(),
              ),
              GoRoute(
                path: ':id',
                name: 'groupDetails',
                builder: (_, state) => GroupDetailScreen(
                  groupId: int.parse(state.pathParameters['id']!),
                ),
                routes: [
                  GoRoute(
                    path: 'edit',
                    name: 'groupEdit',
                    builder: (_, state) => GroupCreateScreen(
                      groupId: int.parse(state.pathParameters['id']!),
                    ),
                  ),
                  GoRoute(
                    path: 'session/:sessionId',
                    name: 'groupLiveSession',
                    builder: (_, state) => GroupLiveSessionScreen(
                      groupId: int.parse(state.pathParameters['id']!),
                      sessionId: int.parse(state.pathParameters['sessionId']!),
                    ),
                    routes: [
                      GoRoute(
                        path: 'student/:studentId',
                        name: 'groupStudentRecitation',
                        builder: (_, state) => GroupStudentRecitationScreen(
                          groupId: int.parse(state.pathParameters['id']!),
                          sessionId: int.parse(state.pathParameters['sessionId']!),
                          studentId: int.parse(state.pathParameters['studentId']!),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/goals',
            name: 'goalsList',
            builder: (_, __) => const GoalListScreen(),
          ),
          GoRoute(
            path: '/calendar',
            name: 'weeklyCalendar',
            builder: (_, __) => const WeeklyCalendarScreen(),
          ),
          GoRoute(
            path: '/reports',
            name: 'reports',
            builder: (_, __) => const ReportsScreen(),
          ),
          GoRoute(
            path: '/review-queue',
            name: 'reviewQueue',
            builder: (_, __) => const ReviewQueueScreen(),
          ),
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (_, __) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/more',
            name: 'more',
            builder: (_, __) => const MoreScreen(),
          ),
        ],
      ),
    ],
  );
});
