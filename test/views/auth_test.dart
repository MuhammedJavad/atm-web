import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:another_task_manager/app.dart';
import 'package:another_task_manager/auth/auth_session.dart';
import 'package:another_task_manager/controllers/planner_controller.dart';
import 'package:another_task_manager/core/router.dart';
import 'package:another_task_manager/data/atm_api.dart';

void main() {
  http.Response ok(Object data) =>
      http.Response(jsonEncode({'is_success': true, 'data': data}), 200);

  Future<AuthSession> launch(
    WidgetTester tester,
    String path,
    Future<http.Response> Function(http.Request) handler,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = AuthSession();
    final router = createRouter(initialLocation: path, session: session);
    addTearDown(router.dispose);
    addTearDown(session.dispose);
    final client = MockClient(handler);
    addTearDown(client.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authSessionProvider.overrideWithValue(session),
          apiProvider.overrideWithValue(
            AtmApi(
              baseUrl: Uri.parse('http://localhost/api/v1'),
              client: client,
              token: () => session.token,
              onUnauthorized: session.signOut,
            ),
          ),
        ],
        child: PlannerApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    return session;
  }

  Future<void> submit(WidgetTester tester, {bool register = false}) async {
    await tester.enterText(find.byType(TextFormField).at(0), 'me@example.com');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'my long password',
    );
    if (register) {
      await tester.enterText(
        find.byType(TextFormField).at(2),
        'my long password',
      );
    }
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'registration signs in, sends bearer token, restores deep link and signs out',
    (tester) async {
      final paths = <String>[];
      final session = await launch(tester, '/week', (request) async {
        paths.add(request.url.path);
        if (request.url.path.endsWith('/users')) {
          expect(jsonDecode(request.body), {
            'email': 'me@example.com',
            'password': 'my long password',
          });
          return ok({'id': 'account', 'email': 'me@example.com'});
        }
        if (request.url.path.endsWith('/sessions')) {
          return ok({'token': 'test-token'});
        }
        expect(request.headers['Authorization'], 'Bearer test-token');
        return ok([]);
      });
      expect(find.text('Welcome back.'), findsOneWidget);
      await tester.ensureVisible(find.text('New here? Create an account'));
      await tester.tap(find.text('New here? Create an account'));
      await tester.pumpAndSettle();
      await submit(tester, register: true);
      expect(session.token, 'test-token');
      expect(paths.take(2), ['/api/v1/users', '/api/v1/sessions']);
      expect(find.byType(NavigationBar), findsOneWidget);
      final nav = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(nav.selectedIndex, 1);
      await tester.tap(find.byTooltip('Sign out'));
      await tester.pumpAndSettle();
      expect(session.token, isNull);
      expect(find.text('Welcome back.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed login preserves inputs and shows backend message', (
    tester,
  ) async {
    await launch(
      tester,
      '/login',
      (_) async => http.Response(
        '{"is_success":false,"message":"Invalid credentials or session"}',
        401,
      ),
    );
    await submit(tester);
    expect(find.text('Invalid credentials or session'), findsOneWidget);
    expect(find.text('me@example.com'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('registration validates password before sending a request', (
    tester,
  ) async {
    var requests = 0;
    await launch(tester, '/register', (_) async {
      requests++;
      return ok({});
    });
    await tester.enterText(find.byType(TextFormField).at(0), 'me@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'short');
    await tester.enterText(find.byType(TextFormField).at(2), 'different');
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(
      find.text('Use a password between 12 and 72 bytes.'),
      findsOneWidget,
    );
    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(requests, 0);
  });

  test('protected 401 clears the session and 204 is accepted', () async {
    final session = AuthSession()..setToken('expired');
    addTearDown(session.dispose);
    final api = AtmApi(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      token: () => session.token,
      onUnauthorized: session.signOut,
      client: MockClient((_) async => http.Response('', 401)),
    );
    await expectLater(
      api.request('GET', 'goals'),
      throwsA(isA<ApiException>()),
    );
    expect(session.token, isNull);
    final logout = AtmApi(
      baseUrl: api.baseUrl,
      client: MockClient((_) async => http.Response('', 204)),
    );
    expect(await logout.request('DELETE', 'sessions/current'), isNull);
  });
}
