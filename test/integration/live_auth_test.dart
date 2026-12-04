import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'dart:convert';

import 'package:another_task_manager/data/atm_api.dart';

void main() {
  const enabled = bool.fromEnvironment('LIVE_API_TEST');
  test(
    'live registration, login, protected planner access and account cleanup',
    () async {
      const endpoint = String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://127.0.0.1:5100/api/v1',
      );
      final client = http.Client();
      addTearDown(client.close);
      String? token;
      var unauthorized = false;
      final api = AtmApi(
        baseUrl: Uri.parse(endpoint),
        client: client,
        token: () => token,
        onUnauthorized: () {
          unauthorized = true;
          token = null;
        },
      );
      final email =
          'flutter-auth-${DateTime.now().microsecondsSinceEpoch}@example.com';
      final password =
          'Temporary-${DateTime.now().microsecondsSinceEpoch}-password';
      final credentials = <String, Object?>{
        'email': email,
        'password': password,
      };
      await expectLater(
        api.request('GET', 'goals'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
      );
      await api.object('POST', 'users', body: credentials);
      try {
        final session = await api.object('POST', 'sessions', body: credentials);
        token = session['token'] as String;
        expect(token, isNotEmpty);
        final claims = jsonDecode(
          utf8.decode(
            base64Url.decode(base64Url.normalize(token!.split('.')[1])),
          ),
        ) as Map<String, dynamic>;
        expect((claims['exp'] as int) - (claims['iat'] as int), 86400);
        final account = await api.object('GET', 'users/me');
        expect(account['email'], email);
        expect(await api.list('goals'), isEmpty);
        expect(await api.list('tasks'), isEmpty);
        await api.object(
          'POST',
          'tasks',
          body: {
            'title': 'Temporary authentication verification',
            'on': '2026-12-01',
            'weekStart': '2026-11-30',
            'goalId': null,
            'description': null,
            'start': null,
            'end': null,
          },
        );
        expect(
          (await api.list('tasks')).single['title'],
          'Temporary authentication verification',
        );
        expect(await api.request('DELETE', 'sessions/current'), isNull);
        // Stateless logout requires the browser to discard its token.
        token = null;
        await expectLater(
          api.request('GET', 'tasks'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'status', 401),
          ),
        );
        token =
            (await api.object('POST', 'sessions', body: credentials))['token']
                as String;
        expect((await api.list('tasks')).length, 1);
        final validToken = token;
        token = 'invalid-token';
        await expectLater(
          api.request('GET', 'goals'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'status', 401),
          ),
        );
        expect(unauthorized, isTrue);
        expect(token, isNull);
        token = validToken;
      } finally {
        // Acquire a fresh token even if a failed assertion cleared the session.
        token = null;
        token =
            (await api.object('POST', 'sessions', body: credentials))['token']
                as String;
        await api.request('DELETE', 'users/me', body: {'password': password});
      }
      await expectLater(
        api.request('GET', 'users/me'),
        // The current backend reports a deleted account as not found.
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)),
      );
    },
    skip: !enabled,
  );
}
