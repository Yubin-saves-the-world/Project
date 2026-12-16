import '../../../inbody/data/inbody_models.dart';
import '../../../../ui/core/theme/app_spacing.dart';
import '../../../../ui/core/widgets/action_controls.dart';
import '../../../routines/presentation/pages/routine_detail_page.dart';
import '../../../routines/presentation/pages/routine_week_page.dart';
import 'package:flutter/material.dart';
import '../../../../core/navigation/home_signal.dart';
import '../../../../ui/core/widgets/design_reference_page.dart';
import '../../../../ui/core/widgets/management_page.dart';
import '../../../../ui/core/widgets/mascot.dart';
import '../../data/models/body_analysis.dart';
import '../analysis_dependencies.dart';
import '../analysis_run_view_model.dart';

class AnalysisRunPage extends StatefulWidget {
  const AnalysisRunPage({
    super.key,
    required this.id,
    required this.dependencies,
  });
  final int id;
  final AnalysisDependencies dependencies;
  @override
  State<AnalysisRunPage> createState() => _AnalysisRunPageState();
}

class _AnalysisRunPageState extends State<AnalysisRunPage>
    with WidgetsBindingObserver {
  late final model = AnalysisRunViewModel(
    widget.dependencies.repository,
    widget.dependencies.pending,
    widget.id,
  )..resume();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (model.result?.status != AnalysisStatus.done &&
          model.result?.status != AnalysisStatus.failed) {
        model.resume();
      }
    } else {
      model.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    model.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final confirmed = await showAppConfirmation(
      context,
      _isMemo ? '기본 루틴을 만들까요?' : '맞춤 루틴을 만들까요?',
      '${_isMemo ? '메모 내용은 반영하지 않고 신체정보와 인바디로 루틴을 새로 만들어요.' : '이 분석으로 앞으로의 추천 루틴을 새로 만들어요.'} 기존 추천 중 예정된 루틴은 교체되며, 직접 만든 일정과 완료 기록은 유지돼요.',
      action: '만들기',
    );
    if (confirmed == true && mounted) await model.generate();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) => ManagementPage(
      title: '체형 분석',
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.page,
          vertical: AppSpacing.medium,
        ),
        children: [
          KkanyangStrip(pool: _mascotPool(), height: 84),
          const SizedBox(height: 16),
          if (model.phase == AnalysisRunPhase.done)
            ..._result()
          else
            AnalysisPanel(
              children: [
                if (model.phase == AnalysisRunPhase.loading ||
                    model.phase == AnalysisRunPhase.pending) ...[
                  const Center(child: CircularProgressIndicator()),
                  const SizedBox(height: AppSpacing.medium),
                  Text(
                    '체형을 분석하고 있어요',
                    style: ReferenceStyle.text(20, 28, weight: FontWeight.w500),
                  ),
                  const Text('잠시 기다려 주세요. 화면을 나가도 분석 기록에서 이어서 확인할 수 있어요.'),
                ] else ...[
                  Text(
                    switch (model.phase) {
                      AnalysisRunPhase.failed => '사진을 다시 확인해 주세요',
                      AnalysisRunPhase.timedOut => '분석이 조금 오래 걸리고 있어요',
                      AnalysisRunPhase.networkError => '연결을 확인해 주세요',
                      _ => '분석 상태를 확인해 주세요',
                    },
                    style: ReferenceStyle.text(20, 28, weight: FontWeight.w500),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    model.phase == AnalysisRunPhase.failed
                        ? analysisFailureMessage(
                            model.result?.errorCode,
                            model.result?.errorMessage,
                          )
                        : model.error ??
                              '같은 분석의 상태를 다시 확인하거나, 나중에 분석 기록에서 확인할 수 있어요.',
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  if ((model.accessCode == 'CONSENT_REQUIRED' ||
                          model.accessCode == 'ONBOARDING_REQUIRED') &&
                      widget.dependencies.onAccessRequired != null)
                    TextButton(
                      onPressed: widget.dependencies.onAccessRequired,
                      child: const Text('동의·신체정보 확인'),
                    ),
                  if (model.phase != AnalysisRunPhase.failed)
                    ReferenceButton('다시 확인', onPressed: model.resume),
                  if (model.phase == AnalysisRunPhase.failed)
                    ReferenceButton(
                      '사진 다시 선택',
                      onPressed: () => Navigator.pop(context),
                    ),
                ],
              ],
            ),
        ],
      ),
    ),
  );
  String _mascotPool() => switch (model.phase) {
    AnalysisRunPhase.done => 'analysisResult',
    AnalysisRunPhase.failed =>
      'analysisFail',
    AnalysisRunPhase.networkError => 'errNet',
    AnalysisRunPhase.timedOut => 'loading',
    _ => 'analysisRun',
  };

  bool get _isMemo => model.result?.source == 'text';

  List<Widget> _result() {
    final result = model.result!;
    return [
      if (_isMemo)
        AnalysisPanel(
          children: [
            Text(
              '몸 상태 메모',
              style: ReferenceStyle.text(20, 28, weight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Text(result.textSummary ?? '메모를 불러오지 못했어요.'),
            const SizedBox(height: 12),
            Text(
              '직접 적은 내용이며 체형을 측정한 결과가 아니에요. 측정하려면 사진으로 분석해 주세요.',
              style: ReferenceStyle.text(12, 18, color: ReferenceStyle.muted),
            ),
          ],
        )
      else ...[
        AnalysisPanel(
          children: [
            Text(
              '분석 결과',
              style: ReferenceStyle.text(20, 28, weight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Text(
              result.score == null ? '점수 산출 불가' : '${result.score}점',
              style: ReferenceStyle.text(30, 39, color: ReferenceStyle.blue),
            ),
            Text(result.bodyType ?? '체형을 분류하지 못했어요.'),
          ],
        ),
        const SizedBox(height: 16),
        AnalysisPanel(
          children: [
            Text(
              '체형 측정',
              style: ReferenceStyle.text(16, 24, weight: FontWeight.w500),
            ),
            for (final (key, label, unavailableKey) in const [
              ('shoulder_tilt_deg', '어깨 기울기', 'shoulder_tilt'),
              ('pelvis_tilt_deg', '골반 기울기', 'pelvis_tilt'),
              ('neck_forward_deg', '목 전방 기울기', 'neck_forward'),
              ('shoulder_hip_ratio', '어깨·골반 비율', 'shoulder_hip_ratio'),
              ('torso_leg_ratio', '상체·다리 비율', 'torso_leg_ratio'),
            ])
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.medium),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(label, style: ReferenceStyle.text(14, 21)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 5,
                      child: Text(
                        result.measures[key] == null
                            ? measurementReason(
                                result.unavailable[unavailableKey],
                              )
                            : '${result.measures[key]!.toStringAsFixed(1)}${key.endsWith('_deg') ? '°' : ''}',
                        textAlign: TextAlign.right,
                        style: ReferenceStyle.text(
                          14,
                          21,
                          color: ReferenceStyle.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
      if (result.judgements.isNotEmpty) ...[
        const SizedBox(height: 16),
        AnalysisPanel(
          children: [
            Text(
              '자세 확인',
              style: ReferenceStyle.text(16, 24, weight: FontWeight.w500),
            ),
            for (final item in result.judgements)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  '${item.label} · ${switch (item.level) {
                    'good' => '양호',
                    'caution' => '확인 필요',
                    _ => '판정 불가',
                  }}'
                  '${item.value == null ? '\n${measurementReason(item.reason)}' : ' (${item.value}${item.unit == 'deg' ? '°' : item.unit ?? ''})'}',
                ),
              ),
          ],
        ),
      ],
      if (result.inbody case final inbody?) ...[
        const SizedBox(height: 16),
        AnalysisPanel(
          children: [
            Text(
              '인바디 (${inbody.dateLabel} 측정)',
              style: ReferenceStyle.text(16, 24, weight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text(
              [
                '체중 ${inbodyNumber(inbody.weightKg)}kg',
                if (inbody.skeletalMuscleKg != null) '골격근량 ${inbodyNumber(inbody.skeletalMuscleKg!)}kg',
                if (inbody.bodyFatPercent != null) '체지방률 ${inbodyNumber(inbody.bodyFatPercent!)}%',
                if (inbody.bmrKcal != null) '기초대사량 ${inbody.bmrKcal}kcal',
              ].join(' · '),
              style: ReferenceStyle.text(14, 21),
            ),
            const SizedBox(height: 4),
            Text(
              '분석일 기준 30일 안의 가장 최근 인바디예요. 맞춤 루틴과 식단 계산에도 반영돼요.',
              style: ReferenceStyle.text(12, 18, color: ReferenceStyle.muted),
            ),
          ],
        ),
      ],
      if (result.comparison case final comparison?) ...[
        const SizedBox(height: 16),
        AnalysisPanel(
          children: [
            Text(
              '목표 체형 비교',
              style: ReferenceStyle.text(16, 24, weight: FontWeight.w500),
            ),
            Text(comparison.summary),
            Text(comparison.detail),
            if (comparison.parts.isNotEmpty)
              Text('우선 운동 부위: ${comparison.parts.join(', ')}'),
          ],
        ),
      ],
      const SizedBox(height: AppSpacing.medium),
      if (model.routines == null)
        ReferenceButton(
          _isMemo ? '기본 루틴 만들기' : '맞춤 루틴 만들기',
          onPressed: _generate,
          busy: model.generating,
        ),
      if (model.routineError != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            model.routineError!,
            style: const TextStyle(color: Colors.red),
          ),
        ),
      if (model.routines != null) ...[
        Text(
          '추천 루틴',
          style: ReferenceStyle.text(16, 24, weight: FontWeight.w500),
        ),
        if (model.routines!.isEmpty) const Text('생성된 추천 루틴이 없어요.'),
        if (widget.dependencies.routines != null && model.routines!.isNotEmpty)
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => RoutineWeekPage(
                  repository: widget.dependencies.routines!,
                  exercises: widget.dependencies.exercises,
                  workouts: widget.dependencies.workouts,
                  date: DateTime.tryParse(model.routines!.first.date),
                  onAccessRequired: widget.dependencies.onAccessRequired,
                ),
              ),
            ),
            child: const Text('주간 루틴 보기'),
          ),

        for (final routine in model.routines!)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.medium),
            child: AnalysisPanel(
              children: [
                Text(
                  routine.date,
                  style: ReferenceStyle.text(
                    12,
                    18,
                    color: ReferenceStyle.muted,
                  ),
                ),
                Text(
                  routine.title,
                  style: ReferenceStyle.text(16, 24, weight: FontWeight.w500),
                ),
                for (final exercise in routine.items) Text(exercise),
                if (widget.dependencies.routines != null)
                  AppActionButton(
                    '루틴 상세 보기',
                    secondary: true,
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => RoutineDetailPage(
                          repository: widget.dependencies.routines!,
                          id: routine.id,
                          exercises: widget.dependencies.exercises,
                          workouts: widget.dependencies.workouts,
                          onAccessRequired:
                              widget.dependencies.onAccessRequired,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 24),
        ReferenceButton('홈으로 가기', onPressed: requestHomeTab),
      ],
    ];
  }
}

class AnalysisPanel extends StatelessWidget {
  const AnalysisPanel({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.all(AppSpacing.medium),
  });
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: ReferenceStyle.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}
