import 'dart:convert';

import 'package:fe/core/network/api_client.dart';
import 'package:fe/core/notifications/local_notifier.dart';
import 'package:fe/features/auth/data/token_store.dart';
import 'package:fe/features/notifications/presentation/notification_settings_page.dart';
import 'package:fe/features/notifications/workout_reminders.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class FakeNotifier implements LocalNotifier {
  final scheduled = <int, (DateTime, String, String, NotificationChannel)>{};
  final cancelled = <int>[];
  var permissionAsks = 0;
  var granted = true;

  @override
  Future<bool> requestPermission() async {
    permissionAsks++;
    return granted;
  }

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    NotificationChannel channel = NotificationChannel.reminder,
  }) async => scheduled[id] = (at, title, body, channel);

  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    scheduled.remove(id);
  }
}

class _Server {
  final settings = <String, Map<String, dynamic>>{
    'workout': {'type': 'workout', 'enabled': true, 'notify_time': null},
    'diet': {'type': 'diet', 'enabled': true, 'notify_time': null},
    'streak_risk': {
      'type': 'streak_risk',
      'enabled': true,
      'notify_time': null,
    },
  };
  final puts = <String, Map<String, dynamic>>{};

  http.Response handle(http.Request r) {
    final path = r.url.path;
    if (path == '/api/notifications/settings') {
      return _json({'items': settings.values.toList()});
    }
    if (path.startsWith('/api/notifications/settings/') && r.method == 'PUT') {
      final type = path.split('/').last;
      final body = jsonDecode(r.body) as Map<String, dynamic>;
      puts[type] = body;
      settings[type] = {...settings[type]!, ...body};
      return _json(settings[type]!);
    }
    if (path == '/api/routines/weekly') {
      final start = DateTime.parse(r.url.queryParameters['week_start']!);
      return _json({
        'week_start': r.url.queryParameters['week_start'],
        'days': [
          for (var i = 0; i < 7; i++)
            {
              'date': _iso(start.add(Duration(days: i))),
              'is_rest_day': i.isOdd,
              'routine': i.isOdd
                  ? null
                  : {'title': '루틴$i', 'status': 'planned'},
            },
        ],
      });
    }
    if (path == '/api/streaks') {
      return _json({
        'current_streak': 3,
        'longest_streak': 3,
        'last_workout_date': '2026-12-02',
      });
    }
    return http.Response('{}', 404);
  }

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  http.Response _json(Object body) => http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Future<ApiClient> _client(_Server server) async {
  final store = MemoryTokenStore();
  await store.write('t');
  return ApiClient(
    baseUrl: 'http://test',
    client: MockClient((r) async => server.handle(r)),
    tokenStore: store,
  );
}

void main() {
  final now = DateTime(2026, 12, 3, 15);

  test('알림 플러그인이 없으면 서버를 부르지 않는다', () async {
    var calls = 0;
    final store = MemoryTokenStore();
    await store.write('t');
    final reminders = WorkoutReminders(now: () => now)
      ..attach(
        ApiClient(
          baseUrl: 'http://test',
          client: MockClient((_) async {
            calls++;
            return http.Response('{}', 200);
          }),
          tokenStore: store,
        ),
      );
    await reminders.refresh();
    await reminders.scheduleRestEnd(now, '스쿼트');
    expect(calls, 0);
  });

  test('주간 루틴과 연속 기록으로 알림을 다시 예약하고 로그아웃하면 지운다', () async {
    final server = _Server();
    final notifier = FakeNotifier();
    final reminders = WorkoutReminders(notifier: notifier, now: () => now)
      ..attach(await _client(server), owner: 'shell');
    await reminders.refresh();
    final ids = notifier.scheduled.keys.toList()..sort();
    expect(ids, [101, 103, 104, 106, 108, 110, 200]);
    expect(notifier.scheduled[101]!.$1, DateTime(2026, 12, 4, 19));
    expect(notifier.scheduled[101]!.$3, '루틴4 루틴이 기다리고 있어요.');
    expect(notifier.scheduled[200]!.$2, '연속 3일, 오늘도 이어 볼까요?');
    expect(notifier.permissionAsks, 1);

    server.settings['workout'] = {
      'type': 'workout',
      'enabled': false,
      'notify_time': null,
    };
    await reminders.refresh();
    expect(notifier.scheduled.keys, [200]);

    await reminders.detach(owner: 'other');
    expect(notifier.scheduled.keys, [200]);
    await reminders.detach(owner: 'shell');
    expect(notifier.scheduled, isEmpty);
    await reminders.refresh();
    expect(notifier.scheduled, isEmpty);
  });

  test('휴식 끝 알림은 따로 예약하고 취소한다', () async {
    final notifier = FakeNotifier();
    final reminders = WorkoutReminders(notifier: notifier, now: () => now);
    final end = now.add(const Duration(seconds: 90));
    await reminders.scheduleRestEnd(end, '스쿼트');
    expect(notifier.scheduled[300], (
      end,
      '휴식 끝',
      '스쿼트 다음 세트를 시작해 볼까요?',
      NotificationChannel.rest,
    ));
    await reminders.cancelRestEnd();
    expect(notifier.scheduled, isEmpty);
  });

  testWidgets('알림 설정 화면에서 끄고 켜면 서버에 저장하고 권한을 묻는다', (tester) async {
    final server = _Server();
    final notifier = FakeNotifier()..granted = false;
    final api = await _client(server);
    final reminders = WorkoutReminders(notifier: notifier, now: () => now)
      ..attach(api);
    await tester.pumpWidget(
      MaterialApp(
        home: NotificationSettingsPage(api: api, reminders: reminders),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('루틴이 있는 날 오후 7시에 알려 드려요.'), findsOneWidget);
    expect(find.byKey(const Key('notify-workout-time')), findsOneWidget);

    await tester.tap(find.byKey(const Key('notify-workout')));
    await tester.pumpAndSettle();
    expect(server.puts['workout'], {'enabled': false});
    expect(find.byKey(const Key('notify-workout-time')), findsNothing);

    await tester.tap(find.byKey(const Key('notify-streak')));
    await tester.pumpAndSettle();
    expect(server.puts['streak_risk'], {'enabled': false});

    await tester.tap(find.byKey(const Key('notify-workout')));
    await tester.pumpAndSettle();
    expect(server.puts['workout'], {'enabled': true});
    expect(find.textContaining('휴대폰 설정에서 MOVID 알림을 허용'), findsOneWidget);
  });
}
