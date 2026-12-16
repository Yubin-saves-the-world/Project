import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_contract.dart';
import '../../../ui/core/theme/app_colors.dart';
import '../../../ui/core/widgets/api_load_view.dart';
import '../../../ui/core/widgets/app_icon.dart';
import '../../../ui/core/widgets/design_reference_page.dart';
import '../../../ui/core/widgets/management_page.dart';

const correctionIssues = {
  'shoulder_tilt': '어깨 기울기',
  'pelvis_tilt': '골반 기울기',
  'neck_forward': '목 전방 기울기',
};

const _disclaimer =
    '의료적 처방이 아닌 일반적인 자세 개선 운동이에요. 통증이 있으면 멈추고 전문가와 상담하세요.';

class CorrectionExercise {
  const CorrectionExercise({
    required this.id,
    required this.issue,
    required this.name,
    required this.amount,
    this.method,
    this.steps = const [],
    this.caution,
    this.holdSeconds,
    this.minutes,
    this.doneToday = false,
  });

  final int id;
  final String issue;
  final String name;
  final String amount;
  final String? method;
  final List<String> steps;
  final String? caution;
  final int? holdSeconds;
  final int? minutes;
  final bool doneToday;

  String get issueLabel => correctionIssues[issue] ?? issue;

  CorrectionExercise copyWith({required bool doneToday}) => CorrectionExercise(
    id: id,
    issue: issue,
    name: name,
    amount: amount,
    method: method,
    steps: steps,
    caution: caution,
    holdSeconds: holdSeconds,
    minutes: minutes,
    doneToday: doneToday,
  );

  factory CorrectionExercise.fromJson(Map<String, dynamic> j) =>
      CorrectionExercise(
        id: j['correction_id'] as int,
        issue: j['target_issue'] as String,
        name: j['name'] as String,
        amount: j['duration_or_reps'] as String,
        method: j['method'] as String?,
        steps: [for (final s in (j['steps'] as List?) ?? const []) s as String],
        caution: j['caution'] as String?,
        holdSeconds: j['hold_seconds'] as int?,
        minutes: j['minutes'] as int?,
        doneToday: j['done_today'] as bool? ?? false,
      );
}

class PostureDiagnosis {
  const PostureDiagnosis({
    required this.issue,
    required this.label,
    required this.level,
    this.value,
    this.previous,
  });

  final String issue, label, level;
  final double? value, previous;

  factory PostureDiagnosis.fromJson(Map<String, dynamic> j) => PostureDiagnosis(
    issue: j['issue'] as String,
    label: j['label'] as String? ?? correctionIssues[j['issue']] ?? '',
    level: j['level'] as String? ?? 'unknown',
    value: (j['value_deg'] as num?)?.toDouble(),
    previous: (j['previous_deg'] as num?)?.toDouble(),
  );

  String get levelLabel => switch (level) {
    'good' => '양호',
    'caution' => '주의',
    'high' => '관리 필요',
    'reference' => '참고',
    _ => '측정 못 함',
  };

  String? get change {
    final v = value, p = previous;
    if (v == null || p == null) return null;
    final diff = v.abs() - p.abs();
    if (diff.abs() < 0.1) return '지난 분석과 비슷해요';
    final amount = '${diff.abs().toStringAsFixed(1)}°';
    return diff < 0 ? '지난 분석보다 $amount 줄었어요' : '지난 분석보다 $amount 늘었어요';
  }
}

class CorrectionOverview {
  const CorrectionOverview({
    required this.analysisId,
    required this.diagnosis,
    required this.flagged,
    required this.today,
    required this.todayMinutes,
    required this.weekDoneDays,
  });

  final int? analysisId;
  final List<PostureDiagnosis> diagnosis;
  final List<String> flagged;
  final List<CorrectionExercise> today;
  final int todayMinutes, weekDoneDays;

  factory CorrectionOverview.fromJson(Map<String, dynamic> j) {
    final items = [
      for (final e in (j['items'] as List?) ?? const [])
        CorrectionExercise.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
    return CorrectionOverview(
      analysisId: j['analysis_id'] as int?,
      diagnosis: [
        for (final e in (j['diagnosis'] as List?) ?? const [])
          PostureDiagnosis.fromJson(Map<String, dynamic>.from(e as Map)),
      ],
      flagged: {for (final e in items) e.issue}.toList(),
      today: [
        for (final e in (j['today'] as List?) ?? const [])
          CorrectionExercise.fromJson(Map<String, dynamic>.from(e as Map)),
      ],
      todayMinutes: j['today_minutes'] as int? ?? 0,
      weekDoneDays: j['week_done_days'] as int? ?? 0,
    );
  }
}

Future<int> _setDone(ApiClient api, int id, bool done) async {
  final json = await api.send(
    done ? 'PUT' : 'DELETE',
    ApiContract.correctionDone(id),
  );
  return json?['week_done_days'] as int? ?? 0;
}

class CorrectionPage extends StatefulWidget {
  const CorrectionPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<CorrectionPage> createState() => _CorrectionPageState();
}

class _CorrectionPageState extends State<CorrectionPage> {
  CorrectionOverview? _data;
  List<CorrectionExercise> _today = const [];
  int _weekDays = 0;
  String? _error, _issue;
  final _pending = <int>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final json = await widget.api.send(
        'GET',
        ApiContract.correctionExercises,
      );
      final data = CorrectionOverview.fromJson(json!);
      if (!mounted) return;
      setState(() {
        _data = data;
        _today = data.today;
        _weekDays = data.weekDoneDays;
        _issue ??= data.flagged.isNotEmpty
            ? data.flagged.first
            : correctionIssues.keys.first;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error = e is StateError
            ? e.message.toString()
            : '교정 운동을 불러오지 못했어요.',
      );
    }
  }

  Future<void> _toggle(CorrectionExercise c) async {
    if (_pending.contains(c.id)) return;
    final next = !c.doneToday;
    setState(() {
      _pending.add(c.id);
      _today = [
        for (final e in _today) e.id == c.id ? e.copyWith(doneToday: next) : e,
      ];
    });
    if (next) HapticFeedback.lightImpact();
    try {
      final days = await _setDone(widget.api, c.id, next);
      if (mounted) setState(() => _weekDays = days);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _today = [
          for (final e in _today)
            e.id == c.id ? e.copyWith(doneToday: !next) : e,
        ];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('저장하지 못했어요. 다시 시도해 주세요.')),
      );
    } finally {
      if (mounted) setState(() => _pending.remove(c.id));
    }
  }

  Future<void> _open(int id) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => CorrectionDetailPage(api: widget.api, id: id),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return ManagementPage(
      title: '자세 교정',
      body: data == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _error!,
                          style: ReferenceStyle.text(
                            14,
                            21,
                            color: AppColors.muted,
                          ),
                        ),
                        TextButton(
                          onPressed: _load,
                          child: const Text('다시 시도'),
                        ),
                      ],
                    ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                children: [
                  const SectionLabel('내 자세'),
                  _diagnosis(data),
                  _todaySection(data),
                  const SectionLabel('항목별 교정 운동'),
                  _issueChips(),
                  const SizedBox(height: 12),
                  _issueList(),
                  const SizedBox(height: 16),
                  Text(
                    _disclaimer,
                    style: ReferenceStyle.text(12, 18, color: AppColors.muted),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _diagnosis(CorrectionOverview data) {
    if (data.analysisId == null || data.diagnosis.isEmpty) {
      return InfoCard(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '체형 분석을 하면 어깨·골반 기울기를 재서 나에게 맞는 교정 운동을 골라 드려요.',
            key: const Key('correction-no-analysis'),
            style: ReferenceStyle.text(14, 21, color: AppColors.muted),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoCard(children: [for (final d in data.diagnosis) _DiagnosisRow(d)]),
        const SizedBox(height: 8),
        Text(
          '사진으로 잰 참고 수치예요. 2.5° 이상이면 주의, 5° 이상이면 관리가 필요해요.',
          style: ReferenceStyle.text(12, 18, color: AppColors.muted),
        ),
      ],
    );
  }

  Widget _todaySection(CorrectionOverview data) {
    final done = _today.where((e) => e.doneToday).length;
    final all = _today.isNotEmpty && done == _today.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  data.todayMinutes > 0
                      ? '오늘의 교정 · 약 ${data.todayMinutes}분'
                      : '오늘의 교정',
                  style: ReferenceStyle.text(16, 24, weight: FontWeight.w500),
                ),
              ),
              Text(
                '$done / ${_today.length}',
                key: const Key('correction-progress'),
                style: ReferenceStyle.text(
                  14,
                  21,
                  color: done == 0 ? AppColors.muted : AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        if (_today.isEmpty)
          const EmptyNote('등록된 교정 운동이 없어요.')
        else
          InfoCard(
            children: [
              for (final c in _today)
                _CheckRow(
                  exercise: c,
                  busy: _pending.contains(c.id),
                  onCheck: () => _toggle(c),
                  onOpen: () => _open(c.id),
                ),
            ],
          ),
        const SizedBox(height: 8),
        Text(
          all
              ? '오늘 교정을 마쳤어요. 최근 7일 중 $_weekDays일 했어요.'
              : _weekDays > 0
              ? '최근 7일 중 $_weekDays일 했어요.'
              : data.flagged.isEmpty
              ? '자세를 유지하는 기본 스트레칭이에요. 하루 한 번이면 충분해요.'
              : '주의가 필요한 자세부터 골랐어요. 하루 한 번이면 충분해요.',
          key: const Key('correction-week'),
          style: ReferenceStyle.text(
            13,
            20,
            color: all ? AppColors.primary : AppColors.muted,
          ),
        ),
      ],
    );
  }

  Widget _issueChips() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final e in correctionIssues.entries)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(e.value),
              selected: _issue == e.key,
              selectedColor: AppColors.primarySoft,
              onSelected: (_) => setState(() => _issue = e.key),
            ),
          ),
      ],
    ),
  );

  Widget _issueList() => ApiLoadView<List<CorrectionExercise>>(
    key: ValueKey(_issue),
    load: () async {
      final json = await widget.api.send(
        'GET',
        '${ApiContract.correctionExercises}?target_issue=$_issue',
      );
      return [
        for (final e in json!['items'] as List)
          CorrectionExercise.fromJson(Map<String, dynamic>.from(e as Map)),
      ];
    },
    builder: (context, items, _) => items.isEmpty
        ? const EmptyNote('등록된 교정 운동이 없어요.')
        : InfoCard(
            children: [
              for (final c in items)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  title: Text(
                    c.name,
                    style: ReferenceStyle.text(15, 22, weight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    c.amount,
                    style: ReferenceStyle.text(13, 20, color: AppColors.muted),
                  ),
                  trailing: const AppIcon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.muted,
                  ),
                  onTap: () => _open(c.id),
                ),
            ],
          ),
  );
}

class _DiagnosisRow extends StatelessWidget {
  const _DiagnosisRow(this.d);
  final PostureDiagnosis d;

  @override
  Widget build(BuildContext context) {
    final warn = d.level == 'caution' || d.level == 'high';
    final change = d.change;
    return Padding(
      key: Key('diagnosis-${d.issue}'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.label, style: ReferenceStyle.text(15, 22)),
                if (change != null)
                  Text(
                    change,
                    style: ReferenceStyle.text(12, 18, color: AppColors.muted),
                  ),
              ],
            ),
          ),
          Text(
            d.value == null ? '-' : '${d.value!.abs().toStringAsFixed(1)}°',
            style: ReferenceStyle.text(16, 24, weight: FontWeight.w500),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: warn
                  ? AppColors.error.withValues(alpha: 0.1)
                  : Colors.white,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              d.levelLabel,
              style: ReferenceStyle.text(
                12,
                18,
                weight: FontWeight.w500,
                color: warn
                    ? AppColors.error
                    : d.level == 'good'
                    ? AppColors.primary
                    : AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.exercise,
    required this.busy,
    required this.onCheck,
    required this.onOpen,
  });
  final CorrectionExercise exercise;
  final bool busy;
  final VoidCallback onCheck, onOpen;

  @override
  Widget build(BuildContext context) {
    final c = exercise;
    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 12, 6),
        child: Row(
          children: [
            IconButton(
              key: Key('correction-check-${c.id}'),
              tooltip: c.doneToday ? '완료 취소' : '완료',
              onPressed: busy ? null : onCheck,
              icon: AppIcon(
                c.doneToday
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 26,
                color: c.doneToday ? AppColors.primary : AppColors.muted,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.name,
                    style: ReferenceStyle.text(
                      15,
                      22,
                      weight: FontWeight.w500,
                      color: c.doneToday ? AppColors.muted : ReferenceStyle.ink,
                    ),
                  ),
                  Text(
                    '${c.issueLabel} · ${c.amount}',
                    style: ReferenceStyle.text(13, 20, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const AppIcon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class CorrectionDetailPage extends StatefulWidget {
  const CorrectionDetailPage({super.key, required this.api, required this.id});

  final ApiClient api;
  final int id;

  @override
  State<CorrectionDetailPage> createState() => _CorrectionDetailPageState();
}

class _CorrectionDetailPageState extends State<CorrectionDetailPage> {
  bool? _done;
  bool _saving = false;

  Future<void> _toggle(bool current) async {
    setState(() => _saving = true);
    try {
      await _setDone(widget.api, widget.id, !current);
      if (!current) HapticFeedback.lightImpact();
      if (mounted) setState(() => _done = !current);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('저장하지 못했어요. 다시 시도해 주세요.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ManagementPage(
    title: '교정 운동',
    body: ApiLoadView<CorrectionExercise>(
      load: () async => CorrectionExercise.fromJson(
        (await widget.api.send(
          'GET',
          ApiContract.correctionExercise(widget.id),
        ))!,
      ),
      builder: (context, c, _) {
        final done = _done ?? c.doneToday;
        final steps = c.steps.isNotEmpty
            ? c.steps
            : [if ((c.method ?? '').isNotEmpty) c.method!];
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Text(
                    c.name,
                    style: ReferenceStyle.text(22, 30, weight: FontWeight.w500),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    [
                      c.issueLabel,
                      c.amount,
                      if (c.minutes != null) '약 ${c.minutes}분',
                    ].join(' · '),
                    style: ReferenceStyle.text(14, 21, color: AppColors.muted),
                  ),
                  if (c.holdSeconds != null) ...[
                    const SizedBox(height: 20),
                    HoldTimer(seconds: c.holdSeconds!),
                  ],
                  const SectionLabel('하는 방법'),
                  InfoCard(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (var i = 0; i < steps.length; i++)
                        Padding(
                          padding: EdgeInsets.only(
                            bottom: i == steps.length - 1 ? 0 : 12,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (steps.length > 1)
                                Container(
                                  width: 24,
                                  height: 24,
                                  margin: const EdgeInsets.only(right: 12),
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primarySoft,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: ReferenceStyle.text(
                                      13,
                                      18,
                                      weight: FontWeight.w500,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              Expanded(
                                child: Text(
                                  steps[i],
                                  style: ReferenceStyle.text(15, 24),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  if (c.caution != null) ...[
                    const SectionLabel('주의할 점'),
                    InfoCard(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Text(
                          c.caution!,
                          key: const Key('correction-caution'),
                          style: ReferenceStyle.text(15, 24),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    _disclaimer,
                    style: ReferenceStyle.text(12, 18, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: done
                    ? OutlinedButton(
                        key: const Key('correction-done'),
                        onPressed: _saving ? null : () => _toggle(true),
                        child: const Text('오늘 완료했어요 · 취소'),
                      )
                    : FilledButton(
                        key: const Key('correction-done'),
                        onPressed: _saving ? null : () => _toggle(false),
                        child: const Text('오늘 완료로 표시'),
                      ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class HoldTimer extends StatefulWidget {
  const HoldTimer({super.key, required this.seconds});
  final int seconds;

  @override
  State<HoldTimer> createState() => _HoldTimerState();
}

class _HoldTimerState extends State<HoldTimer> {
  Timer? _timer;
  late int _left = widget.seconds;

  bool get _running => _timer != null;

  void _start() {
    if (_left == 0) _left = widget.seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _left--);
      if (_left <= 0) {
        _left = 0;
        _timer?.cancel();
        _timer = null;
        HapticFeedback.heavyImpact();
        HapticFeedback.vibrate();
      }
    });
    setState(() {});
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _timer = null);
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _timer = null;
      _left = widget.seconds;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final finished = _left == 0;
    return InfoCard(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            SizedBox.square(
              dimension: 72,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: _left / widget.seconds,
                    strokeWidth: 6,
                    strokeCap: StrokeCap.round,
                    backgroundColor: Colors.white,
                    color: AppColors.primary,
                  ),
                  Center(
                    child: Text(
                      '$_left',
                      key: const Key('hold-left'),
                      style: ReferenceStyle.text(
                        22,
                        28,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                finished
                    ? '잘했어요! 필요하면 반대쪽도 해 주세요.'
                    : _running
                    ? '자세를 유지하며 천천히 숨 쉬세요.'
                    : '${widget.seconds}초 동안 자세를 유지해요.',
                style: ReferenceStyle.text(14, 21),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('hold-toggle'),
                onPressed: _running ? _pause : _start,
                child: Text(
                  _running
                      ? '일시정지'
                      : finished
                      ? '다시 하기'
                      : _left < widget.seconds
                      ? '이어 하기'
                      : '타이머 시작',
                ),
              ),
            ),
            if (!finished && _left < widget.seconds) ...[
              const SizedBox(width: 8),
              TextButton(onPressed: _reset, child: const Text('처음부터')),
            ],
          ],
        ),
      ],
    );
  }
}
