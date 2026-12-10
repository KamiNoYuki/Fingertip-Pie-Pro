import 'package:flutter/material.dart';

import '../../features/activity/presentation/pages/nearby_sign_page.dart';
import '../../features/activity/presentation/pages/sign_scan_page.dart';
import '../../features/activity/presentation/pages/site_registration_page.dart';

import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/providers/core_providers.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/openid_guide_page.dart';
import '../../features/activity/presentation/pages/activity_detail_page.dart';
import '../../features/activity/presentation/pages/activity_page.dart';
import '../../features/activity/presentation/pages/registration_queue_page.dart';
import '../../features/activity/presentation/pages/sign_history_page.dart';
import '../../features/activity/presentation/pages/sign_out_evaluation_page.dart';
import '../../features/activity/presentation/pages/pending_sign_out_page.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/home/presentation/pages/splash_page.dart';
import '../../features/network_inspector/presentation/pages/network_inspector_page.dart';
import '../../features/profile/data/models/profile_scores.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/profile/presentation/pages/profile_score_page.dart';
import '../../features/profile/presentation/providers/user_provider.dart';
import '../../features/settings/presentation/pages/about_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import 'animated_branch_container.dart';
import 'app_navigation_shell.dart';
import 'route_names.dart';
import '../../features/schedule/presentation/pages/schedule_page.dart';

part 'app_router.g.dart';

MaterialPage<void> _appPage(GoRouterState state, Widget child) =>
    MaterialPage<void>(
      key: state.pageKey,
      name: state.name ?? state.path,
      arguments: <String, String>{
        ...state.pathParameters,
        ...state.uri.queryParameters,
      },
      restorationId: state.pageKey.value,
      child: child,
    );

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final refresh = ValueNotifier<int>(0);
  // Reading the provider here starts credential restoration before the first
  // redirect is evaluated. The notifier then refreshes redirects as it moves
  // from loading to authenticated or unauthenticated.
  ref.read(authProvider);
  ref.listen(authProvider, (previous, next) => refresh.value++);
  // Initialize the signed-in profile independently of routing.
  ref.listen(currentUserProvider, (_, _) {});
  final dioClient = ref.read(dioClientProvider);
  void onUnauthorized() => ref
      .read(authProvider.notifier)
      .invalidateSession(dioClient.unauthorizedToken);
  dioClient.unauthorized.addListener(onUnauthorized);
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: RouteNames.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final onLogin =
          state.matchedLocation == RouteNames.login ||
          state.matchedLocation == RouteNames.openIdGuide;
      final onSplash = state.matchedLocation == RouteNames.splash;
      if (auth.isLoading) {
        // Keep a user on the login form while a login request is in flight,
        // while initial restoration remains on the splash route.
        return onLogin ? null : RouteNames.splash;
      }
      final session = auth.asData?.value;
      if (session == null) return onLogin ? null : RouteNames.login;
      return onLogin || onSplash ? RouteNames.activity : null;
    },
    routes: [
      GoRoute(
        path: RouteNames.registrationQueue,
        pageBuilder: (context, state) =>
            _appPage(state, const RegistrationQueuePage()),
      ),
      GoRoute(path: RouteNames.home, redirect: (_, _) => RouteNames.activity),
      GoRoute(
        path: RouteNames.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: RouteNames.login,
        pageBuilder: (context, state) => _appPage(state, const LoginPage()),
        routes: [
          GoRoute(
            path: 'openid-guide',
            pageBuilder: (context, state) =>
                _appPage(state, const OpenIdGuidePage()),
          ),
        ],
      ),
      GoRoute(
        path: RouteNames.networkInspector,
        pageBuilder: (context, state) =>
            _appPage(state, const NetworkInspectorPage()),
        routes: [
          GoRoute(
            path: ':requestId',
            pageBuilder: (context, state) => _appPage(
              state,
              NetworkInspectorPage(
                selectedRequestId: state.pathParameters['requestId']!,
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '${RouteNames.activity}/:id/evaluation-preview',
        pageBuilder: (context, state) {
          final details = state.extra;
          if (details is! SignOutEvaluationRouteContext ||
              details.query.activityId.toString() !=
                  state.pathParameters['id']) {
            return _appPage(
              state,
              const Scaffold(body: Center(child: Text('请返回活动重新查看评价。'))),
            );
          }
          return _appPage(
            state,
            SignOutEvaluationPage(
              query: details.query,
              originatingSession: details.session,
            ),
          );
        },
      ),
      StatefulShellRoute(
        pageBuilder: (context, state, navigationShell) => _appPage(
          state,
          AppNavigationShell(
            navigationShell: navigationShell,
            location: state.uri.path,
          ),
        ),
        navigatorContainerBuilder: (context, navigationShell, children) =>
            AnimatedBranchContainer(
              currentIndex: navigationShell.currentIndex,
              children: children,
            ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.activity,
                pageBuilder: (context, state) =>
                    _appPage(state, const ActivityPage()),
                routes: [
                  GoRoute(
                    path: ':id',
                    // Root overlays such as the queue must not push a second shell.
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => _appPage(
                      state,
                      ActivityDetailPage(id: state.pathParameters['id']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.schedule,
                pageBuilder: (context, state) =>
                    _appPage(state, const SchedulePage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.profile,
                pageBuilder: (context, state) =>
                    _appPage(state, const ProfilePage()),
                routes: [
                  GoRoute(
                    path: '${RouteNames.profileScoreSegment}/:board',
                    parentNavigatorKey: rootNavigatorKey,
                    redirect: (context, state) =>
                        ScoreBoard.fromSlug(state.pathParameters['board']) ==
                            null
                        ? RouteNames.profile
                        : null,
                    pageBuilder: (context, state) => _appPage(
                      state,
                      ProfileScorePage(
                        board: ScoreBoard.fromSlug(
                          state.pathParameters['board'],
                        )!,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'my-activities',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        _appPage(state, const HomePage()),
                  ),
                  GoRoute(
                    path: 'pending-sign-out',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        _appPage(state, const PendingSignOutPageView()),
                  ),
                  GoRoute(
                    path: 'nearby-sign',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        _appPage(state, const NearbySignPage()),
                  ),
                  GoRoute(
                    path: 'site-registration',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => _appPage(
                      state,
                      state.extra is SiteRegistrationContext
                          ? SiteRegistrationPage(
                              context: state.extra as SiteRegistrationContext,
                            )
                          : const Scaffold(
                              body: Center(child: Text('请重新扫描现场报名二维码。')),
                            ),
                    ),
                  ),
                  GoRoute(
                    path: 'scan-sign',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => _appPage(
                      state,
                      SignScanPage(
                        activityId: state.extra is String
                            ? state.extra as String
                            : null,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'sign-history',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        _appPage(state, const SignHistoryPage()),
                  ),
                  GoRoute(
                    path: 'settings',
                    pageBuilder: (context, state) =>
                        _appPage(state, const SettingsPage()),
                    routes: [
                      GoRoute(
                        path: 'about',
                        pageBuilder: (context, state) =>
                            _appPage(state, const AboutPage()),
                        routes: [
                          GoRoute(
                            path: 'licenses',
                            pageBuilder: (context, state) =>
                                _appPage(state, const OpenSourceLicensesPage()),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorPageBuilder: (context, state) => _appPage(
      state,
      Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => context.go(RouteNames.activity),
            child: const Text('返回活动广场'),
          ),
        ),
      ),
    ),
  );
  ref.onDispose(() {
    dioClient.unauthorized.removeListener(onUnauthorized);
    router.dispose();
    refresh.dispose();
  });
  return router;
}
