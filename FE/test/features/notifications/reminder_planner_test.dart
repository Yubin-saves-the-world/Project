import 'package:fe/features/notifications/data/reminder_planner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 3, 15, 0);
  final days = [
    PlannedDay(date: DateTime(2026, 12, 2), title: '하체', planned: true),
    PlannedDay(date: DateTime(2026, 12, 3), title: '가슴', planned: true),
    PlannedDay(date: DateTime(2026, 12, 4)),
    PlannedDay(date: DateTime(2026, 12, 5), title: '등', planned: false),
    PlannedDay(date: DateTime(2026, 12, 6), title: '어깨', planned: true),
    PlannedDay(date: DateTime(2026, 12, 17), title: '팔', planned: true),
  ];

  test('설정값은 서버 목록에서 읽고 이상한 시간은 저녁 7시로 둔다', () {
    final s = ReminderSettings.fromItems([
      {'type': 'workout', 'enabled': true, 'notify_time': '07:30:00'},
      {'type': 'streak_risk', 'enabled': false, 'notify_time': null},
    ]);
    expect(
      (s.workout, s.workoutHour, s.workoutMinute, s.streak),
      (true, 7, 30, false),
    );
    expect(s.workoutTimeLabel, '오전 7시 30분');
    final bad = ReminderSettings.fromItems([
      {'type': 'workout', 'enabled': false, 'notify_time': '25:00'},
    ]);
    expect((bad.workout, bad.workoutHour, bad.streak), (false, 19, true));
    expect(const ReminderSettings(workoutHour: 12).workoutTimeLabel, '오후 12시');
  });

  test('주간 응답의 휴식일과 완료한 날은 계획된 날로 보지 않는다', () {
    expect(
      PlannedDay.fromJson({
        'date': '2026-12-04',
        'is_rest_day': true,
        'routine': null,
      })!.planned,
      false,
    );
    final done = PlannedDay.fromJson({
      'date': '2026-12-05',
      'is_rest_day': false,
      'routine': {'title': '등', 'status': 'done'},
    })!;
    expect((done.planned, done.title), (false, '등'));
    expect(PlannedDay.fromJson({'date': 'x'}), isNull);
  });

  test('루틴이 남은 날만 2주 안에서 정한 시간에 알린다', () {
    final plan = ReminderPlanner.plan(
      now: now,
      settings: const ReminderSettings(streak: false),
      days: days,
      streak: 0,
    );
    expect(plan.map((p) => p.id), [100, 103]);
    expect(plan.first.at, DateTime(2026, 12, 3, 19));
    expect(plan.first.body, '가슴 루틴이 기다리고 있어요.');
    expect(plan.last.at, DateTime(2026, 12, 6, 19));
  });

  test('알림 시간이 지난 오늘은 건너뛰고 꺼 두면 아무것도 없다', () {
    final late = ReminderPlanner.plan(
      now: DateTime(2026, 12, 3, 20),
      settings: const ReminderSettings(streak: false),
      days: days,
      streak: 0,
    );
    expect(late.map((p) => p.id), [103]);
    expect(
      ReminderPlanner.plan(
        now: now,
        settings: const ReminderSettings(workout: false, streak: false),
        days: days,
        streak: 5,
      ),
      isEmpty,
    );
  });

  test('연속 기록은 오늘 아직 안 했을 때만 밤 9시에 알린다', () {
    final plan = ReminderPlanner.plan(
      now: now,
      settings: const ReminderSettings(workout: false),
      days: const [],
      streak: 4,
      lastWorkout: DateTime(2026, 12, 2),
    );
    expect(plan.single.id, ReminderPlanner.streakId);
    expect(plan.single.at, DateTime(2026, 12, 3, 21));
    expect(plan.single.title, '연속 4일, 오늘도 이어 볼까요?');
    expect(plan.single.body, contains('연속 5일'));
    for (final (streak, last, at) in [
      (4, DateTime(2026, 12, 3), now),
      (0, null, now),
      (4, DateTime(2026, 12, 2), DateTime(2026, 12, 3, 21, 30)),
    ]) {
      expect(
        ReminderPlanner.plan(
          now: at,
          settings: const ReminderSettings(workout: false),
          days: const [],
          streak: streak,
          lastWorkout: last,
        ),
        isEmpty,
      );
    }
  });
}
