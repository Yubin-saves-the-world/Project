import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_contract.dart';
import '../../../ui/core/theme/app_colors.dart';
import '../../../ui/core/widgets/design_reference_page.dart';
import '../../../ui/core/widgets/management_page.dart';
import '../data/reminder_planner.dart';
import '../workout_reminders.dart';

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({
    super.key,
    required this.api,
    this.reminders,
  });
  final ApiClient api;
  final WorkoutReminders? reminders;

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  ReminderSettings? _settings;
  String? _error, _notice;
  bool _busy = false;

  WorkoutReminders get _reminders =>
      widget.reminders ?? WorkoutReminders.instance;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final response = await widget.api.send(
        'GET',
        ApiContract.notificationSettings,
      );
      final items = [
        for (final item in (response?['items'] as List?) ?? const [])
          if (item is Map) Map<String, dynamic>.from(item),
      ];
      if (mounted) {
        setState(() => _settings = ReminderSettings.fromItems(items));
      }
    } catch (_) {
      if (mounted) setState(() => _error = '알림 설정을 불러오지 못했어요.');
    }
  }

  String _time(int h, int m) =>
      '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

  Future<void> _save(
    String type,
    Map<String, dynamic> body,
    ReminderSettings next,
  ) async {
    final enabling = body['enabled'] == true;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await widget.api.send(
        'PUT',
        ApiContract.notificationSetting(type),
        body: body,
      );
      if (!mounted) return;
      setState(() => _settings = next);
      if (enabling && !await _reminders.notifier.requestPermission()) {
        if (mounted) {
          setState(() => _notice = '휴대폰 설정에서 MOVID 알림을 허용해야 알림이 와요.');
        }
      }
      await _reminders.refresh();
    } catch (_) {
      if (mounted) setState(() => _error = '저장하지 못했어요. 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickTime(ReminderSettings s) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: s.workoutHour, minute: s.workoutMinute),
      helpText: '운동 알림 시간',
    );
    if (picked == null || !mounted) return;
    await _save(
      'workout',
      {'enabled': true, 'notify_time': _time(picked.hour, picked.minute)},
      ReminderSettings(
        workout: true,
        workoutHour: picked.hour,
        workoutMinute: picked.minute,
        streak: s.streak,
      ),
    );
  }

  Widget _switchRow({
    required Key key,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: ReferenceStyle.text(15, 22)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: ReferenceStyle.text(13, 20, color: AppColors.muted),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          key: key,
          value: value,
          onChanged: _busy ? null : onChanged,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = _settings;
    return ManagementPage(
      title: '알림 설정',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          if (s == null && _error == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error != null) ...[
            Text(
              _error!,
              style: ReferenceStyle.text(13, 20, color: AppColors.error),
            ),
            if (s == null)
              TextButton(onPressed: _load, child: const Text('다시 시도')),
          ],
          if (s != null) ...[
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  _switchRow(
                    key: const Key('notify-workout'),
                    title: '운동 알림',
                    subtitle: '루틴이 있는 날 ${s.workoutTimeLabel}에 알려 드려요.',
                    value: s.workout,
                    onChanged: (v) => _save(
                      'workout',
                      {'enabled': v},
                      ReminderSettings(
                        workout: v,
                        workoutHour: s.workoutHour,
                        workoutMinute: s.workoutMinute,
                        streak: s.streak,
                      ),
                    ),
                  ),
                  if (s.workout) ...[
                    const Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: AppColors.border,
                    ),
                    InkWell(
                      key: const Key('notify-workout-time'),
                      onTap: _busy ? null : () => _pickTime(s),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '알림 시간',
                                style: ReferenceStyle.text(15, 22),
                              ),
                            ),
                            Text(
                              s.workoutTimeLabel,
                              style: ReferenceStyle.text(
                                15,
                                22,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: AppColors.border,
                  ),
                  _switchRow(
                    key: const Key('notify-streak'),
                    title: '연속 기록 알림',
                    subtitle: '연속 기록이 끊길 것 같은 날 밤 9시에 알려 드려요.',
                    value: s.streak,
                    onChanged: (v) => _save(
                      'streak_risk',
                      {'enabled': v},
                      ReminderSettings(
                        workout: s.workout,
                        workoutHour: s.workoutHour,
                        workoutMinute: s.workoutMinute,
                        streak: v,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_notice != null) ...[
              const SizedBox(height: 12),
              Text(
                _notice!,
                style: ReferenceStyle.text(13, 20, color: AppColors.error),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              '휴식 타이머 알림은 운동 중에 앱을 나가 있을 때 휴식이 끝나면 알려 드려요.',
              style: ReferenceStyle.text(13, 20, color: AppColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}
