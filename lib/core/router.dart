import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_session.dart';
import '../views/screens/auth_screen.dart';
import '../views/screens/goal_detail_screen.dart';
import '../views/screens/goals_screen.dart';
import '../views/screens/today_screen.dart';
import '../views/screens/task_detail_screen.dart';
import '../views/screens/week_screen.dart';
import '../views/widgets/planner_shell.dart';
import '../views/widgets/planner_page.dart';

GoRouter createRouter({String? initialLocation, AuthSession? session}) =>
    GoRouter(
      initialLocation: initialLocation,
      refreshListenable: session,
      redirect: (context, state) {
        if (session == null) return null;
        final isAuth =
            state.uri.path == '/login' || state.uri.path == '/register';
        final next = state.uri.queryParameters['next'];
        final destination =
            next != null &&
                next.startsWith('/') &&
                !next.startsWith('//') &&
                next != '/login' &&
                next != '/register'
            ? next
            : '/today';
        if (session.signedIn) return isAuth ? destination : null;
        return isAuth
            ? null
            : Uri(
                path: '/login',
                queryParameters: {
                  if (state.uri.path != '/') 'next': state.uri.toString(),
                },
              ).toString();
      },
      routes: [
        GoRoute(path: '/login', builder: (_, _) => const AuthScreen()),
        GoRoute(
          path: '/register',
          builder: (_, _) => const AuthScreen(register: true),
        ),
        GoRoute(path: '/', redirect: (_, _) => '/today'),
        ShellRoute(
          builder: (context, state, child) =>
              PlannerShell(location: state.uri.path, child: child),
          routes: [
            GoRoute(
              path: '/task/:id',
              builder: (_, state) => PlannerPage(
                name: state.uri.path,
                child: TaskDetailScreen(id: state.pathParameters['id']!),
              ),
            ),
            GoRoute(
              path: '/today',
              builder: (_, _) =>
                  const PlannerPage(name: 'today', child: TodayScreen()),
            ),
            GoRoute(
              path: '/week',
              builder: (_, _) =>
                  const PlannerPage(name: 'week', child: WeekScreen()),
            ),
            GoRoute(
              path: '/month',
              builder: (_, _) => const PlannerPage(
                name: 'month',
                child: GoalsScreen(monthly: true),
              ),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (_, state) => PlannerPage(
                    name: state.uri.path,
                    child: GoalDetailScreen(
                      id: state.pathParameters['id']!,
                      monthly: true,
                    ),
                  ),
                ),
              ],
            ),
            GoRoute(
              path: '/year',
              builder: (_, _) => const PlannerPage(
                name: 'year',
                child: GoalsScreen(monthly: false),
              ),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (_, state) => PlannerPage(
                    name: state.uri.path,
                    child: GoalDetailScreen(
                      id: state.pathParameters['id']!,
                      monthly: false,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('This page is not in your planner.'),
              TextButton(
                onPressed: () => context.go('/today'),
                child: const Text('Go to today'),
              ),
            ],
          ),
        ),
      ),
    );
