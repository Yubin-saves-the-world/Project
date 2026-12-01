import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_contract.dart';
import '../../../../ui/core/theme/app_colors.dart';
import '../../../../ui/core/widgets/api_load_view.dart';
import '../../../../ui/core/widgets/design_reference_page.dart';
import '../../../../ui/core/widgets/management_page.dart';
import '../../../exercises/data/models/exercise.dart';

class WorkoutStats {
  const WorkoutStats({
    required this.currentStreak,
    required this.longestStreak,
    required this.workoutDays,
    required this.logCount,
    required this.totalVolume,
    required this.trend,
    required this.byPart,
    required this.best,
  });

  final int currentStreak;
  final int longestStreak;
  final int workoutDays;
  final int logCount;
  final double totalVolume;
  final List<(DateTime, double)> trend;
  final List<(String, int)> byPart;
  final List<(String, double)> best;
}

class WorkoutStatsPage extends StatefulWidget {
  const WorkoutStatsPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<WorkoutStatsPage> createState() => _WorkoutStatsPageState();
}

class _WorkoutStatsPageState extends State<WorkoutStatsPage> {
  int _days = 7;

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static double _num(Object? v) => (v as num?)?.toDouble() ?? 0;

  Future<WorkoutStats> _load() async {
    final end = DateUtils.dateOnly(DateTime.now());
    final start = end.subtract(Duration(days: _days - 1));
    final streak = (await widget.api.send('GET', ApiContract.streaks))!;
    final s = (await widget.api.send(
      'GET',
      '${ApiContract.workoutStats}?start_date=${_iso(start)}&end_date=${_iso(end)}',
    ))!;
    return WorkoutStats(
      currentStreak: streak['current_streak'] as int,
      longestStreak: streak['longest_streak'] as int,
      workoutDays: s['workout_days'] as int,
      logCount: s['log_count'] as int,
      totalVolume: _num(s['total_volume_kg']),
      trend: [
        for (final e in s['volume_trend'] as List)
          (DateTime.parse((e as Map)['date'] as String), _num(e['volume_kg'])),
      ],
      byPart: [for (final e in s['by_part'] as List) ((e as Map)['target_part'] as String, e['count'] as int)],
      best: [for (final e in s['best_weights'] as List) ((e as Map)['name'] as String, _num(e['max_weight_kg']))],
    );
  }

  static String _kg(double v) => v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) => ManagementPage(
    title: '운동 통계',
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Row(
            children: [
              for (final d in const [7, 30, 90])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('최근 $d일'),
                    selected: _days == d,
                    selectedColor: AppColors.primarySoft,
                    onSelected: (_) => setState(() => _days = d),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ApiLoadView<WorkoutStats>(
            key: ValueKey(_days),
            load: _load,
            builder: (context, s, _) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Row(
                  children: [
                    _tile('연속 운동', '${s.currentStreak}일'),
                    const SizedBox(width: 8),
                    _tile('최장 기록', '${s.longestStreak}일'),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _tile('운동한 날', '${s.workoutDays}일'),
                    const SizedBox(width: 8),
                    _tile('총 볼륨', '${_kg(s.totalVolume)}kg'),
                  ],
                ),
                if (s.logCount == 0)
                  const EmptyNote('이 기간에 끝낸 운동이 없어요.')
                else ...[
                  const SectionLabel('날짜별 볼륨'),
                  InfoCard(padding: const EdgeInsets.all(16), children: [_VolumeBars(points: s.trend)]),
                  const SectionLabel('부위별 운동 횟수'),
                  InfoCard(
                    children: [
                      for (final p in s.byPart)
                        _line(exerciseParts[p.$1] ?? p.$1, '${p.$2}회'),
                    ],
                  ),
                  if (s.best.isNotEmpty) ...[
                    const SectionLabel('종목별 최고 무게'),
                    InfoCard(children: [for (final b in s.best) _line(b.$1, '${_kg(b.$2)}kg')]),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _tile(String label, String value) => Expanded(
    child: InfoCard(
      padding: const EdgeInsets.all(16),
      children: [
        Text(label, style: ReferenceStyle.text(12, 18, color: AppColors.muted)),
        const SizedBox(height: 4),
        Text(value, style: ReferenceStyle.text(20, 28, weight: FontWeight.w500)),
      ],
    ),
  );

  Widget _line(String title, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row(
      children: [
        Expanded(child: Text(title, style: ReferenceStyle.text(15, 22))),
        Text(value, style: ReferenceStyle.text(14, 21, color: AppColors.muted)),
      ],
    ),
  );
}

class _VolumeBars extends StatelessWidget {
  const _VolumeBars({required this.points});

  final List<(DateTime, double)> points;

  @override
  Widget build(BuildContext context) {
    final max = points.fold<double>(0, (m, p) => p.$2 > m ? p.$2 : m);
    return SizedBox(
      height: 140,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final p in points)
            Expanded(
              child: Tooltip(
                message: '${p.$1.month}/${p.$1.day} · ${p.$2.toStringAsFixed(0)}kg',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        height: max == 0 ? 0 : 110 * p.$2 / max,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        points.length <= 10 ? '${p.$1.day}' : '',
                        style: ReferenceStyle.text(11, 16, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
