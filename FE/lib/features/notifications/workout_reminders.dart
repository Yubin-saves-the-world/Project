import 'package:flutter/foundation.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_contract.dart';
import '../../core/notifications/local_notifier.dart';
import 'data/reminder_planner.dart';

class WorkoutReminders {
  WorkoutReminders({LocalNotifier? notifier, DateTime Function()? now})
    : notifier = notifier ?? NoopNotifier(),
      now = now ?? DateTime.now;

  static WorkoutReminders instance = WorkoutReminders();

  LocalNotifier notifier;
  final DateTime Function() now;
  ApiClient? _api;
  Object? _owner;
  Future<void> _queue = Future.value();

  void attach(ApiClient api, {Object? owner}) {
    _api = api;
    _owner = owner;
  }

  Future<void> detach({Object? owner}) {
    if (owner != null && owner != _owner) return Future.value();
    _api = null;
    _owner = null;
    if (!enabled) return Future.value();
    return _enqueue(() async {
      for (final id in [
        ...ReminderPlanner.reminderIds,
        ReminderPlanner.restId,
      ]) {
        await notifier.cancel(id);
      }
    });
  }

  bool get enabled => notifier is! NoopNotifier;

  Future<void> refresh() => enabled ? _enqueue(_refresh) : Future.value();

  Future<void> _enqueue(Future<void> Function() task) {
    final next = _queue.then((_) => task()).catchError((Object e) {
      debugPrint('reminder sync failed: $e');
    });
    _queue = next;
    return next;
  }

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<ReminderSettings> loadSettings() async {
    final api = _api;
    if (api == null) return const ReminderSettings();
    final response = await api.send('GET', ApiContract.notificationSettings);
    final items = [
      for (final item in (response?['items'] as List?) ?? const [])
        if (item is Map) Map<String, dynamic>.from(item),
    ];
    return ReminderSettings.fromItems(items);
  }

  Future<void> _refresh() async {
    final api = _api;
    if (api == null) return;
    final settings = await loadSettings();
    final current = now();
    final today = DateTime(current.year, current.month, current.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final days = <PlannedDay>[];
    var streak = 0;
    DateTime? last;
    if (settings.workout) {
      for (final start in [monday, monday.add(const Duration(days: 7))]) {
        final week = await api.send(
          'GET',
          '${ApiContract.weeklyRoutines}?week_start=${_iso(start)}',
        );
        for (final day in (week?['days'] as List?) ?? const []) {
          if (day is! Map) continue;
          final parsed = PlannedDay.fromJson(Map<String, dynamic>.from(day));
          if (parsed != null) days.add(parsed);
        }
      }
    }
    if (settings.streak) {
      final data = await api.send('GET', ApiContract.streaks);
      streak = data?['current_streak'] as int? ?? 0;
      last = DateTime.tryParse(data?['last_workout_date'] as String? ?? '');
    }
    if (_api != api) return;
    final planned = ReminderPlanner.plan(
      now: current,
      settings: settings,
      days: days,
      streak: streak,
      lastWorkout: last,
    );
    if (planned.isNotEmpty) await notifier.requestPermission();
    for (final id in ReminderPlanner.reminderIds) {
      await notifier.cancel(id);
    }
    for (final item in planned) {
      await notifier.schedule(
        id: item.id,
        at: item.at,
        title: item.title,
        body: item.body,
      );
    }
  }

  Future<void> scheduleRestEnd(DateTime at, String exercise) async {
    if (!enabled) return;
    await _enqueue(
      () => notifier.schedule(
        id: ReminderPlanner.restId,
        at: at,
        title: '휴식 끝',
        body: '$exercise 다음 세트를 시작해 볼까요?',
        channel: NotificationChannel.rest,
      ),
    );
  }

  Future<void> askPermission() async {
    if (enabled) await notifier.requestPermission();
  }

  Future<void> cancelRestEnd() => enabled
      ? _enqueue(() => notifier.cancel(ReminderPlanner.restId))
      : Future.value();
}
