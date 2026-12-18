import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/theme/theme_controller.dart';
import '../features/auth/login_page.dart';
import '../features/common/not_found_page.dart';
import '../features/groups/group_select_page.dart';
import '../features/home/home_page.dart';
import '../features/meetings/meeting_detail_page.dart';
import '../features/meetings/meetings_page.dart';
import '../features/meetings/new_meeting_page.dart';
import '../features/meetings/review_page.dart';
import '../features/plan/plan_page.dart';
import '../features/plan/suggest_book_page.dart';
import '../features/profile/add_book_page.dart';
import '../features/profile/profile_page.dart';
import '../features/style_guide/style_guide_page.dart';
import 'app_shell.dart';
import 'routes.dart';
import 'session_controller.dart';

/// Where a user may go, given the session. Kept pure so it can be tested
/// without building the app.
///
/// - signed out: only the login screen
/// - signed in, no group yet: only the group picker
/// - signed in with a group: everything; the login screen sends to home
String? authRedirect(SessionController session, String path) {
  final atLogin = path == Routes.login;
  final atGroups = path == Routes.groups;
  if (!session.signedIn) return atLogin ? null : Routes.login;
  if (session.groupId == null) return atGroups ? null : Routes.groups;
  if (atLogin) return Routes.home;
  return null;
}

/// Four tabs in a [StatefulShellRoute.indexedStack]: each tab keeps its own
/// back stack, so switching tabs does not lose an open meeting. Review,
/// "Kitap öner" and "Okuduğum kitabı ekle" open over the tabs (full screen,
/// no bottom bar), as in the design.
GoRouter buildRouter(
  SessionController session, {
  String initialLocation = Routes.home,
}) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    refreshListenable: session,
    redirect: (context, state) => authRedirect(session, state.uri.path),
    errorBuilder: (context, state) => const NotFoundPage(),
    routes: [
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: Routes.groups,
        builder: (context, state) => const GroupSelectPage(),
      ),
      GoRoute(
        path: Routes.styleGuide,
        builder: (context, state) => StyleGuidePage(
          themeController: Provider.of<ThemeController>(context, listen: false),
        ),
      ),
      GoRoute(
        path: Routes.newMeetingPath,
        builder: (context, state) => NewMeetingPage(
          planId: state.uri.queryParameters['plan'],
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.meetings,
                builder: (context, state) => const MeetingsPage(),
                routes: [
                  GoRoute(
                    path: ':meetingId',
                    builder: (context, state) => MeetingDetailPage(
                      meetingId: state.pathParameters['meetingId']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'review',
                        parentNavigatorKey: rootKey,
                        builder: (context, state) => ReviewPage(
                          meetingId: state.pathParameters['meetingId']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.plan,
                builder: (context, state) => const PlanPage(),
                routes: [
                  GoRoute(
                    path: 'suggest',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => const SuggestBookPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (context, state) => const ProfilePage(),
                routes: [
                  GoRoute(
                    path: 'add-book',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => const AddBookPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
