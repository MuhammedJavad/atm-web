import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:another_task_manager/data/api_json.dart';
import 'package:another_task_manager/data/api_planner_repository.dart';
import 'package:another_task_manager/data/atm_api.dart';
import 'package:another_task_manager/models/planner_task.dart';

void main() {
  const id = '1200000000000000001';
  const parent = '1200000000000000003';
  const taskJson =
      '{"id":$id,"title":"Task","notes":null,"goalId":$parent,"completed":true,"on":"2026-11-08","weekStart":"2026-11-02","start":"09:00:15","end":"10:00:30"}';
  ApiPlannerRepository repository(
    Future<http.Response> Function(http.Request) handler,
  ) => ApiPlannerRepository(
    AtmApi(
      baseUrl: Uri.parse('http://localhost:5100/api/v1'),
      client: MockClient(handler),
    ),
  );
  http.Response ok(String data) =>
      http.Response('{"is_success":true,"data":$data,"errors":[]}', 200);

  test(
    'JSON preserves uint64 numeric spelling and leaves quoted text alone',
    () {
      final value = ApiJson.decode(
        '{"id":$id,"text":"$id \\" 123","number":17}',
      ) as Map<String, dynamic>;
      expect(value['id'], id);
      expect(value['text'], '$id \\" 123'.replaceFirst('\\"', '"'));
      expect(value['number'], 17);
      expect(
        ApiJson.encode({'goalId': ApiId(id), 'notes': id}),
        '{"goalId":$id,"notes":"$id"}',
      );
      expect(() => ApiId('0'), throwsFormatException);
      expect(() => ApiId('1.2'), throwsFormatException);
    },
  );
  test('loads goals and tasks from actual server DTOs with empty nullable fields', () async {
    final repo = repository(
      (request) async => request.url.path.endsWith('goals')
          ? ok(
              '[{"id":$parent,"title":"Year","type":"year","in":"2026-01-01","parentId":null},{"id":1200000000000000004,"title":"Month","type":"month","in":"2026-11-01","parentId":$parent}]',
            )
          : ok('[$taskJson]'),
    );
    final data = await repo.load();
    expect(data.years.single.id, parent);
    expect(data.months.single.yearGoalId, parent);
    expect(data.tasks.single.id, id);
    expect(data.tasks.single.notes, '');
    expect(data.tasks.single.startTime, '09:00:15');
    expect(data.tasks.single.goalId, parent);
  });
  test(
    'completion PUT includes full editable resource and exact numeric IDs',
    () async {
      final repo = repository((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, '/api/v1/tasks/$id');
        expect(request.body, contains('"goalId":$parent'));
        final body = ApiJson.decode(request.body) as Map<String, dynamic>;
        expect(body['on'], '2026-11-08');
        expect(body['weekStart'], '2026-11-02');
        expect(body['start'], '09:00:15');
        expect(body['end'], '10:00:30');
        expect(body['completed'], true);
        expect(body['notes'], isNull);
        return ok('{"entityId":$id}');
      });
      final task = ApiPlannerRepository.taskFromApi(
        ApiJson.decode(taskJson) as Map<String, dynamic>,
      );
      expect(await repo.saveTask(task, create: false), id);
    },
  );
  test('create uses POST and accepts server ID, delete accepts 202', () async {
    final repo = repository((request) async {
      if (request.method == 'DELETE') {
        return http.Response('{"is_success":true,"errors":[]}', 202);
      }
      expect(request.method, 'POST');
      expect(request.body, isNot(contains('completed')));
      return ok('{"entityId":$id}');
    });
    expect(
      await repo.saveTask(
        PlannerTask(id: 'draft', title: 'Task', date: DateTime(2026, 11, 8)),
        create: true,
      ),
      id,
    );
    await repo.deleteGoal(id);
  });
  test('propagates server validation and unavailable errors', () async {
    final repo = repository(
      (request) async => http.Response(
        jsonEncode({
          'is_success': false,
          'message': 'end must be after start',
          'errors': <String>[],
        }),
        422,
      ),
    );
    await expectLater(
      repo.load(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'status', 422)
            .having((e) => e.message, 'message', 'end must be after start'),
      ),
    );
    final offline = repository(
      (request) async => throw http.ClientException('offline'),
    );
    await expectLater(
      offline.load(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          contains('Go server'),
        ),
      ),
    );
  });
  test('individual task read preserves seconds on a subsequent edit', () async {
    final repo = repository((request) async => ok(taskJson));
    final task = await repo.getTask(id);
    expect(task.copyWith(title: 'Edited').startTime, '09:00:15');
    expect(task.copyWith(completed: false).endTime, '10:00:30');
  });
}
