import '../../../../ui/core/theme/app_spacing.dart';
import '../../../../ui/core/widgets/action_controls.dart';
import '../../../workout/presentation/pages/workout_page.dart';
import '../../../exercises/presentation/pages/exercise_list_page.dart';
import 'package:flutter/material.dart';
import '../../../../ui/core/widgets/design_reference_page.dart';
import '../../../exercises/presentation/pages/exercise_detail_page.dart';
import 'home_parts.dart';
import '../../../routines/data/models/routine.dart';
import '../../../routines/presentation/pages/routine_detail_page.dart';
import '../home_server_view_model.dart';

class ServerRecommendationCard extends StatelessWidget {
  const ServerRecommendationCard({
    super.key,
    required this.model,
    required this.onEdit,
    required this.onAnalysis,
    this.band = true,
  });
  final bool band;
  final HomeServerViewModel model;
  final VoidCallback onEdit;
  final VoidCallback? onAnalysis;
  @override
  Widget build(BuildContext context) {
    final routine = model.recommendation;
    if (model.loading || model.dayLoading) {
      return HomeSection(
        band: band,
        children: const [Center(child: CircularProgressIndicator())],
      );
    }
    if (model.error != null || model.dayError != null) {
      return HomeSection(
        band: band,
        children: [
          Text(model.error ?? model.dayError!),
          TextButton(onPressed: model.refresh, child: const Text('다시 확인')),
        ],
      );
    }
    if (routine == null) {
      final fresh = model.analysisCount == 0;
      return HomeSection(
        band: band,
        children: [
          Text(
            '추천 루틴',
            style: ReferenceStyle.text(21, 30, weight: FontWeight.w500),
          ),
          if (fresh) ...[
            const SizedBox(height: 4),
            Text(
              '체형을 분석하고 나에게 맞는 루틴을 받아 보세요.',
              style: ReferenceStyle.text(14, 21, color: ReferenceStyle.muted),
            ),
          ],
          const SizedBox(height: 16),
          if (onAnalysis != null)
            ReferenceButton(
              fresh ? '체형 분석하고 루틴 받기' : '분석 결과에서 루틴 만들기',
              onPressed: onAnalysis,
            ),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              style: TextButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: const Size(44, 44),
              ),
              onPressed: model.local.canWrite && !model.busy ? onEdit : null,
              child: const Text('직접 일정 만들기'),
            ),
          ),
        ],
      );
    }
    final done = routine.items.where((e) => e.done).length;
    final next = routine.items.where((e) => !e.done).firstOrNull;
    final exercises = model.dependencies.exercises;
    return HomeSection(
      band: band,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    routine.title,
                    style: ReferenceStyle.text(21, 30, weight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 6,
                    children: [
                      Text(
                        '추천 루틴',
                        style: ReferenceStyle.text(
                          13,
                          20,
                          color: ReferenceStyle.blue,
                        ),
                      ),
                      Text(
                        '${routine.minutes}분 · ${routineStatusLabel(routine.status)}',
                        style: ReferenceStyle.text(
                          13,
                          20,
                          color: ReferenceStyle.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: model.busy ? null : onEdit,
              child: const Text('직접 일정 정하기'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ReferenceButton(
          '루틴 상세 보기',
          onPressed: () => _detail(context, routine.id),
        ),
        const SizedBox(height: 12),
        if (done > 0) ...[
          HomeProgressBar(done / routine.items.length),
          const SizedBox(height: 6),
        ],
        Text(
          '$done/${routine.items.length}종목 완료',
          style: ReferenceStyle.text(13, 20, color: ReferenceStyle.blue),
        ),
        const SizedBox(height: 8),
        for (final (i, item) in routine.items.take(4).indexed)
          HomeExerciseRow(
            number: i + 1,
            name: item.exercise.name,
            detail: '${item.sets}세트 · ${item.reps}회',
            done: item.done,
            next: item == next,
            showNextBadge: done > 0 && item == next,
            onTap: exercises == null
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ExerciseDetailPage(
                        repository: exercises,
                        id: item.exercise.id,
                        workouts: model.dependencies.workouts,
                        onAccessRequired: model.dependencies.onAccessRequired,
                      ),
                    ),
                  ),
          ),
      ],
    );
  }

  Future<void> _detail(BuildContext context, int id) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RoutineDetailPage(
          repository: model.dependencies.routines,
          id: id,
          workouts: model.dependencies.workouts,
          exercises: model.dependencies.exercises,
          onAccessRequired: model.dependencies.onAccessRequired,
        ),
      ),
    );
    if (context.mounted) await model.refresh();
  }
}

class ServerHomeRecordCard extends StatelessWidget {
  const ServerHomeRecordCard({
    super.key,
    required this.model,
    required this.onRecords,
  });
  final HomeServerViewModel model;
  final VoidCallback onRecords;
  @override
  Widget build(BuildContext context) => HomeSection(
    band: false,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              '운동 기록',
              style: ReferenceStyle.text(16, 24, weight: FontWeight.w500),
            ),
          ),
          TextButton(
            onPressed: onRecords,
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 32),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('보기'),
          ),
        ],
      ),
      Text(
        '${model.selected.month}월 ${model.selected.day}일',
        style: ReferenceStyle.text(12, 18, color: ReferenceStyle.muted),
      ),
      const SizedBox(height: 8),
      if (model.loading || model.dayLoading)
        const Text('기록을 불러오는 중이에요.')
      else if (model.dayError != null || model.error != null) ...[
        Text(model.dayError ?? model.error!),
        TextButton(onPressed: model.refresh, child: const Text('다시 확인')),
      ] else if (model.stats == null)
        const Text('기록을 다시 확인해 주세요.')
      else if (model.stats!.count == 0)
        Text('아직 완료한 운동이 없어요.', style: ReferenceStyle.text(14, 21))
      else
        Text(
          '${model.stats!.count}개 완료 기록 · ${model.sets}세트 · 총 볼륨 ${model.volume.toStringAsFixed(0)}kg',
          style: ReferenceStyle.text(14, 21),
        ),
      if (model.dependencies.workouts != null &&
          model.dependencies.exercises != null) ...[
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: InkWell(
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.add_rounded, size: 18, color: ReferenceStyle.blue),
                const SizedBox(width: 6),
                Text(
                  '자유 운동 시작',
                  style: ReferenceStyle.text(
                    14,
                    21,
                    weight: FontWeight.w500,
                    color: ReferenceStyle.blue,
                  ),
                ),
              ],
            ),
          ),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ExerciseListPage(
                  repository: model.dependencies.exercises!,
                  workouts: model.dependencies.workouts,
                  onAccessRequired: model.dependencies.onAccessRequired,
                ),
              ),
            );
            if (context.mounted) await model.refresh();
          },
          ),
        ),
      ],
      if (model.activeLoaded &&
          model.error == null &&
          model.active.isNotEmpty) ...[
        const SizedBox(height: 12),
        for (final active in model.active)
          Padding(
            padding: EdgeInsets.only(
              bottom: active == model.active.last ? 0 : AppSpacing.small,
            ),
            child: AppActionRow(
              active.name,
              key: ValueKey('home-resume-${active.id}'),
              icon: Icons.play_circle_outline_rounded,
              subtitle:
                  '${model.dependencies.workouts == null ? '진행 중' : '이어하기'} · ${active.sets}세트 · ${active.volume.toStringAsFixed(0)}kg',
              onPressed: model.dependencies.workouts != null
                  ? () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => WorkoutPage(
                            dependencies: model.dependencies.workouts!,
                            logId: active.id,
                          ),
                        ),
                      );
                      if (context.mounted) await model.refresh();
                    }
                  : () => showModalBottomSheet<void>(
                      context: context,
                      showDragHandle: true,
                      builder: (context) => SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                active.name,
                                style: ReferenceStyle.text(
                                  20,
                                  28,
                                  weight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '${active.sets}세트 완료 · 총 볼륨 ${active.volume.toStringAsFixed(0)}kg',
                              ),
                              const Text('진행 중인 운동이에요.'),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ),
      ],
    ],
  );
}
