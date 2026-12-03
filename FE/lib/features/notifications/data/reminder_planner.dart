class ReminderSettings {
  const ReminderSettings({
    this.workout = true,
    this.workoutHour = defaultHour,
    this.workoutMinute = 0,
    this.streak = true,
  });
  static const defaultHour = 19;
  static const streakHour = 21;
  final bool workout, streak;
  final int workoutHour, workoutMinute;

  String get workoutTimeLabel {
    final period = workoutHour < 12 ? '오전' : '오후';
    final h = workoutHour % 12 == 0 ? 12 : workoutHour % 12;
    return workoutMinute == 0 ? '$period $h시' : '$period $h시 $workoutMinute분';
  }

  factory ReminderSettings.fromItems(List<Map<String, dynamic>> items) {
    Map<String, dynamic>? find(String type) {
      for (final item in items) {
        if (item['type'] == type) return item;
      }
      return null;
    }

    final workout = find('workout');
    final streak = find('streak_risk');
    final time = (workout?['notify_time'] as String?)?.split(':');
    final hour = time == null ? null : int.tryParse(time[0]);
    final minute = time == null || time.length < 2
        ? null
        : int.tryParse(time[1]);
    final valid =
        hour != null &&
        minute != null &&
        hour >= 0 &&
        hour < 24 &&
        minute >= 0 &&
        minute < 60;
    return ReminderSettings(
      workout: workout?['enabled'] as bool? ?? true,
      workoutHour: valid ? hour : defaultHour,
      workoutMinute: valid ? minute : 0,
      streak: streak?['enabled'] as bool? ?? true,
    );
  }
}

class PlannedDay {
  const PlannedDay({required this.date, this.title, this.planned = false});
  final DateTime date;
  final String? title;
  final bool planned;

  static PlannedDay? fromJson(Map<String, dynamic> json) {
    final date = DateTime.tryParse(json['date'] as String? ?? '');
    if (date == null) return null;
    final routine = json['routine'];
    if (json['is_rest_day'] == true || routine is! Map) {
      return PlannedDay(date: date);
    }
    return PlannedDay(
      date: date,
      title: routine['title'] as String?,
      planned: routine['status'] == 'planned',
    );
  }
}

class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });
  final int id;
  final DateTime at;
  final String title, body;
}

class ReminderPlanner {
  static const workoutBaseId = 100;
  static const horizonDays = 14;
  static const streakId = 200;
  static const restId = 300;
  static List<int> get reminderIds => [
    for (var i = 0; i < horizonDays; i++) workoutBaseId + i,
    streakId,
  ];

  static List<PlannedReminder> plan({
    required DateTime now,
    required ReminderSettings settings,
    required List<PlannedDay> days,
    required int streak,
    DateTime? lastWorkout,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final result = <PlannedReminder>[];
    if (settings.workout) {
      for (final day in days) {
        final date = DateTime(day.date.year, day.date.month, day.date.day);
        final offset = date.difference(today).inDays;
        if (!day.planned || offset < 0 || offset >= horizonDays) continue;
        final at = date.add(
          Duration(
            hours: settings.workoutHour,
            minutes: settings.workoutMinute,
          ),
        );
        if (!at.isAfter(now)) continue;
        final title = day.title?.trim();
        result.add(
          PlannedReminder(
            id: workoutBaseId + offset,
            at: at,
            title: '오늘은 운동하는 날이에요',
            body: title == null || title.isEmpty
                ? '오늘 루틴이 기다리고 있어요.'
                : '$title 루틴이 기다리고 있어요.',
          ),
        );
      }
    }
    final workedToday =
        lastWorkout != null &&
        lastWorkout.year == today.year &&
        lastWorkout.month == today.month &&
        lastWorkout.day == today.day;
    final streakAt = today.add(
      const Duration(hours: ReminderSettings.streakHour),
    );
    if (settings.streak &&
        streak > 0 &&
        !workedToday &&
        streakAt.isAfter(now)) {
      result.add(
        PlannedReminder(
          id: streakId,
          at: streakAt,
          title: '연속 $streak일, 오늘도 이어 볼까요?',
          body: '오늘 운동하면 연속 ${streak + 1}일이 돼요. 짧게라도 움직여 봐요.',
        ),
      );
    }
    return result;
  }
}
