import '../../../../ui/core/widgets/dialog_actions.dart';
import '../../../workout/presentation/pages/workout_page.dart';
import '../../../../ui/core/widgets/app_icon.dart';
import '../../../../ui/core/widgets/mascot.dart';
import '../../../workout/presentation/pages/workout_history_page.dart';
import '../home_server_dependencies.dart';
import '../home_server_view_model.dart';
import '../widgets/server_home_cards.dart';
import '../widgets/home_parts.dart';
import '../../../exercises/presentation/pages/exercise_detail_page.dart';
import 'dart:math' as math;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../auth/data/models/onboarding_progress.dart';
import '../../../../ui/core/widgets/design_reference_page.dart';
import '../../data/home_preview_repository.dart';
import '../home_view_model.dart';
import 'workout_calendar_page.dart';
import 'weekly_routine_editor.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.onboarding,
    this.onOpenMyPage,
    this.onOpenExercises,
    this.loggingOut = false,
    this.logoutError,
    this.repository,
    this.today,
    this.server,
    this.onOpenAnalysis,
    this.onOpenShop,
    this.onOpenDiet,
    this.onOpenCorrection,
    this.loadDietKcal,
    this.loadPostureIssues,
    this.refreshToken = 0,
    this.isActive = true,
  });
  final OnboardingProgress? onboarding;
  final VoidCallback? onOpenMyPage;
  final VoidCallback? onOpenExercises;
  final bool loggingOut;
  final String? logoutError;
  final HomePreviewRepository? repository;
  final DateTime? today;
  final HomeServerDependencies? server;
  final VoidCallback? onOpenAnalysis;
  final VoidCallback? onOpenShop;
  final VoidCallback? onOpenDiet;
  final VoidCallback? onOpenCorrection;
  final Future<int?> Function()? loadDietKcal;
  final Future<int?> Function()? loadPostureIssues;
  final int refreshToken;
  final bool isActive;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  Timer? _clockTimer;
  bool _openingManual = false;
  bool _exerciseDone(int index) =>
      model.exerciseDone(index) || (server?.manualDone(index) ?? false);
  int get _routineDoneCount =>
      model.routineItems.where((e) => _exerciseDone(e.exercise)).length;
  bool get _routineDone =>
      model.routineItems.isNotEmpty &&
      _routineDoneCount == model.routineItems.length;
  late final HomeViewModel model;
  HomeServerViewModel? server;
  static const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
  @override
  void initState() {
    super.initState();
    model = HomeViewModel(
      repository:
          widget.repository ??
          LocalHomePreviewRepository(
            widget.onboarding?.account?.storageOwner ?? 'demo',
          ),
      today: widget.today,
      frequency: widget.onboarding?.profile?.weeklyFrequency ?? 3,
    );
    WidgetsBinding.instance.addObserver(this);
    server = widget.server == null
        ? null
        : HomeServerViewModel(widget.server!, model);
    _refresh();
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        final previous = HomeViewModel.dateKey(model.today);
        model.refreshClock().then((_) {
          if (mounted &&
              widget.isActive &&
              (previous != HomeViewModel.dateKey(model.today) ||
                  server != null)) {
            server?.refresh();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    server?.dispose();
    model.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.isActive) _refresh();
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshToken != oldWidget.refreshToken ||
        (widget.isActive && !oldWidget.isActive)) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    if (server?.busy == true) return;
    await model.refreshClock();
    await model.initialize();
    if (mounted) await server?.refresh();
  }

  Future<void> _chooseRecommended() async {
    final data = server;
    if (data == null || !data.canChoose) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('추천 루틴으로 교체할까요?'),
        content: const Text(
          '선택한 날짜에는 추천 루틴을 사용해요. 다른 날짜와 반복 일정, 완료한 기록은 유지돼요.',
        ),
        actions: [
          DialogActions([
              DialogChoice(child: const Text('내 운동 유지'), onPressed: () => Navigator.pop(context, false)),
              DialogChoice(child: const Text('추천 루틴으로 교체'), onPressed: () => Navigator.pop(context, true), primary: true),
          ]),
        ],
      ),
    );
    if (confirmed == true && mounted) await data.chooseRecommended();
  }

  Future<void> _releaseRest() async {
    if (server != null && await server!.restoreRestDay()) return;
    if (mounted) await _editSchedule();
  }

  TextStyle _text(
    double size, {
    Color color = ReferenceStyle.ink,
    bool bold = false,
  }) => ReferenceStyle.text(
    size,
    size * 1.5,
    color: color,
    weight: bold ? FontWeight.w500 : FontWeight.w400,
  );
  void _info(String title, String body) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Text(body),
      actions: [
        DialogActions([
            DialogChoice(child: const Text('확인'), onPressed: () => Navigator.pop(context), primary: true),
        ]),
      ],
    ),
  );
  Future<void> _editSchedule() async {
    if (!model.canWrite || server?.busy == true) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => WeeklyRoutineEditor(
          model: model,
          date: model.selectedDate,
          onOpenExercises: widget.onOpenExercises,
        ),
      ),
    );
    if (saved == true && mounted) {
      await server?.manualSaved();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('일정을 저장했어요.')));
    }
  }

  Widget _restButton() => TextButton.icon(
    key: const Key('home-rest-toggle'),
    onPressed: model.canWrite ? _editSchedule : null,
    style: TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: const Size(44, 32),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: _text(12),
    ),
    icon: const AppIcon(Icons.edit_calendar_outlined, size: 16),
    label: const Text('일정 수정'),
  );

  Future<void> _routine() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  model.selectedRoutine?.title ?? '운동 루틴',
                  style: _text(20, bold: true),
                ),
                for (final item in model.routineItems)
                  ListTile(
                    title: Text(HomeViewModel.exercises[item.exercise].name),
                    subtitle: Text('${item.sets}세트 · ${item.reps}회'),
                    trailing: _exerciseDone(item.exercise)
                        ? const Text('완료')
                        : !model.isToday
                        ? const Text('조회')
                        : const AppIcon(Icons.play_circle_outline_rounded),
                    onTap:
                        !model.isToday ||
                            !model.canWrite ||
                            _exerciseDone(item.exercise)
                        ? null
                        : () {
                            Navigator.pop(context);
                            _exercise(item.exercise);
                          },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _serverExercise(int index) async {
    if (_openingManual || !model.isToday) return;
    final dependencies = widget.server;
    final resolver = server?.manualExercises;
    if (resolver == null || dependencies?.workouts == null) {
      _info('운동을 시작할 수 없어요', '서버 운동 연결을 확인한 뒤 다시 시도해 주세요.');
      return;
    }
    setState(() => _openingManual = true);
    try {
      final exercise = await resolver.resolve(index);
      if (!mounted || !model.isToday) return;
      final item = model.itemFor(model.selectedDate, index);
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => WorkoutPage(
            dependencies: dependencies!.workouts!,
            exerciseId: exercise.id,
            targetSets: item?.sets,
            targetReps: item?.reps,
          ),
        ),
      );
      if (mounted) await _refresh();
    } catch (e) {
      if (mounted) {
        _info(
          '운동을 시작할 수 없어요',
          e is StateError
              ? e.message.toString()
              : '서버 운동 정보를 확인하지 못했어요. 다시 시도해 주세요.',
        );
      }
    } finally {
      if (mounted) setState(() => _openingManual = false);
    }
  }

  Future<void> _exercise(int index, {bool resume = false}) async {
    if (_openingManual) return;
    if (!model.canWrite) return;
    await model.refreshClock();
    if (!mounted) return;
    final current = model.active;
    if (server != null && current?.exercise == index) resume = true;
    if (resume) {
      if (current == null) return;
      index = current.exercise;
    } else {
      if (!model.isToday) return;
      if (current != null && current.exercise != index) {
        final choice = await showDialog<String>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('진행 중인 운동이 있어요'),
            content: Text(
              '${HomeViewModel.exercises[current.exercise].name}을 진행 중이에요. 이어하거나 취소한 뒤 새 종목을 시작해 주세요.',
            ),
            actions: [
              DialogActions([
                  DialogChoice(child: const Text('기존 운동 이어하기'), onPressed: () => Navigator.pop(context, 'resume'), primary: true),
                  DialogChoice(child: const Text('취소하고 새 운동'), onPressed: () => Navigator.pop(context, 'replace')),
                  DialogChoice(child: const Text('닫기'), onPressed: () => Navigator.pop(context)),
              ]),
            ],
          ),
        );
        if (choice == null || !mounted) return;
        if (choice == 'resume') {
          index = current.exercise;
          resume = true;
        } else if (!await model.cancelActive() || !mounted) {
          return;
        }
      }
      if (!resume && server != null) {
        await _serverExercise(index);
        return;
      }
      if (!resume && !await model.start(index)) return;
    }
    if (!mounted || model.active == null) return;
    final exercise = HomeViewModel.exercises[model.active!.exercise];
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => server == null
          ? _WorkoutPreviewForm(model: model, exercise: exercise)
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (server != null)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('이 운동 기록은 현재 기기에 저장돼요.'),
                  ),
                Flexible(
                  child: _WorkoutPreviewForm(model: model, exercise: exercise),
                ),
              ],
            ),
    );
  }

  Future<void> _records() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => widget.server?.workouts != null
            ? WorkoutHistoryPage(
                server: widget.server,
                local: model,
                initialDate: model.selectedDate,
              )
            : WorkoutCalendarPage(
                model: model,
                serverRepository: widget.server?.repository,
              ),
      ),
    );
    if (mounted) await server?.refresh();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([model, ?server]),
    builder: (context, _) => Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: _refreshable(
              SingleChildScrollView(
                physics: server == null
                    ? null
                    : const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(top: 12, bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                      child: _header(),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      child: Row(
                        children: [
                          for (var i = 0; i < 7; i++) ...[
                            if (i > 0) const SizedBox(width: 6),
                            Expanded(
                              child: Semantics(
                                button: true,
                                selected: sameDate(
                                  model.week[i],
                                  model.selectedDate,
                                ),
                                label:
                                    '${weekdays[i]}요일 ${model.week[i].day}일, ${completedDay(model.week[i])
                                        ? '운동 완료'
                                        : _planned(model.week[i])
                                        ? '운동 예정'
                                        : model.routineFor(model.week[i]) == null
                                        ? '일정 미설정'
                                        : '휴식일'}',
                                child: InkWell(
                                  key: ValueKey('home-weekday-$i'),
                                  onTap: server?.busy == true
                                      ? null
                                      : () {
                                          model.select(model.week[i]);
                                          server?.loadDay();
                                        },
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minHeight: 62,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                      horizontal: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          sameDate(
                                            model.week[i],
                                            model.selectedDate,
                                          )
                                          ? ReferenceStyle.blue
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          weekdays[i],
                                          style: ReferenceStyle.text(
                                            11,
                                            16,
                                            color:
                                                sameDate(
                                                  model.week[i],
                                                  model.selectedDate,
                                                )
                                                ? Colors.white
                                                : ReferenceStyle.muted,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${model.week[i].day}',
                                          style: ReferenceStyle.text(
                                            13,
                                            20,
                                            weight: FontWeight.w500,
                                            color:
                                                sameDate(
                                                  model.week[i],
                                                  model.selectedDate,
                                                )
                                                ? Colors.white
                                                : completedDay(model.week[i])
                                                ? ReferenceStyle.blue
                                                : _planned(model.week[i])
                                                ? ReferenceStyle.ink
                                                : ReferenceStyle.muted,
                                          ),
                                        ),
                                        SizedBox(
                                          height: 18,
                                          child: Center(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: _dayMark(model.week[i]),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (model.loading) const LinearProgressIndicator(),
                          if (model.error != null)
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    model.error!,
                                    style: _text(12, color: Colors.red),
                                  ),
                                ),
                                if (!model.loaded)
                                  TextButton(
                                    onPressed: model.loading
                                        ? null
                                        : model.initialize,
                                    child: const Text('다시 불러오기'),
                                  ),
                              ],
                            ),
                          if (widget.logoutError != null)
                            Text(
                              '로그아웃하지 못했어요. 다시 시도해 주세요.',
                              style: _text(12, color: Colors.red),
                            ),
                          if (model.active != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Material(
                                color: homeTint,
                                borderRadius: BorderRadius.circular(14),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  leading: const AppIcon(
                                    Icons.play_circle_outline_rounded,
                                    color: ReferenceStyle.blue,
                                  ),
                                  title: const Text('이어서 운동하기'),
                                  subtitle: Text(
                                    HomeViewModel
                                        .exercises[model.active!.exercise]
                                        .name,
                                  ),
                                  onTap: () => _exercise(
                                    model.active!.exercise,
                                    resume: true,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    _routineCard(
                      server != null &&
                              (server!.usesRecommended ||
                                  model.selectedRoutine == null)
                          ? ServerRecommendationCard(
                              model: server!,
                              onEdit: _editSchedule,
                              onChoose: _chooseRecommended,
                              onAnalysis: widget.onOpenAnalysis,
                              band: false,
                            )
                          : _routineSection(),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (server != null &&
                              !server!.usesRecommended &&
                              model.selectedRoutine != null &&
                              server!.recommendation != null)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: server!.canChoose
                                    ? _chooseRecommended
                                    : null,
                                child: const Text('추천 루틴으로 교체'),
                              ),
                            ),
                          if (server?.warning != null) ...[
                            Text(
                              server!.warning!,
                              style: _text(12, color: Colors.red),
                            ),
                            TextButton(
                              onPressed: server!.refresh,
                              child: const Text('동기화 다시 확인'),
                            ),
                          ],
                          if (server?.error != null &&
                              model.selectedRoutine != null) ...[
                            Text(
                              server!.error!,
                              style: _text(12, color: Colors.red),
                            ),
                            TextButton(
                              onPressed: server!.refresh,
                              child: const Text('서버 다시 확인'),
                            ),
                          ],
                          if (server?.accessCode == 'ONBOARDING_REQUIRED' &&
                              widget.server?.onAccessRequired != null)
                            TextButton(
                              onPressed: widget.server!.onAccessRequired,
                              child: const Text('신체정보 확인'),
                            ),
                        ],
                      ),
                    ),
                    if (widget.onOpenDiet != null ||
                        widget.onOpenCorrection != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
                        child: _infoTiles(),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
                      child: _missionSection(),
                    ),
                    if (_mascotNews)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                        child: KkanyangStrip(
                          pool: _mascotPool(),
                          values: {'n': server?.streak.$1 ?? 0},
                          height: 72,
                        ),
                      ),
                    const SizedBox(height: 10),
                    if (server == null)
                      _recordCard()
                    else
                      ServerHomeRecordCard(model: server!, onRecords: _records),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  String get _greeting {
    final today = model.today;
    if (model.active != null) return '운동하는 중';
    if (completedDay(today)) return '오늘 운동 끝';
    if (_planned(today)) return '오늘은 운동하는 날';
    if (model.routineFor(today) == null) return '일정을 정해 볼까요';
    return '오늘은 쉬는 날';
  }

  Widget _pill({
    required Widget leading,
    required String label,
    required VoidCallback? onTap,
    required String tooltip,
    Key? key,
    Color color = ReferenceStyle.ink,
  }) => Tooltip(
    message: tooltip,
    child: Material(
      key: key,
      color: homeBand,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                leading,
                const SizedBox(width: 5),
                Text(
                  label,
                  style: ReferenceStyle.text(
                    15,
                    22,
                    weight: FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _header() {
    final date = model.today;
    final streak = server?.streakLabel ?? '${model.streak}일';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${date.month}월 ${date.day}일 ${weekdays[date.weekday - 1]}요일',
                style: ReferenceStyle.text(13, 20, color: ReferenceStyle.muted),
              ),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.end,
              children: [
                _pill(
                  key: const Key('home-streak'),
                  tooltip: '연속 운동',
                  leading: const ItemImage(ItemIcon.flame, size: 18),
                  label: streak.replaceAll('일', ''),
                  color: streak.startsWith('0')
                      ? ReferenceStyle.muted
                      : ReferenceStyle.ink,
                  onTap: () => _info(
                    '연속 운동 기록',
                    server?.streakDescription ?? '${model.streak}일 연속 운동했어요.',
                  ),
                ),
                if (widget.onOpenShop != null)
                  _pill(
                    key: const Key('home-gems'),
                    tooltip: '무빗 · 상점',
                    leading: const ItemImage(ItemIcon.coin, size: 18),
                    label: server?.gems == null ? '상점' : '${server!.gems}',
                    color: (server?.gems ?? 1) == 0
                        ? ReferenceStyle.muted
                        : ReferenceStyle.ink,
                    onTap: widget.onOpenShop,
                  ),
                if (widget.onOpenMyPage != null)
                  _pill(
                    tooltip: '마이페이지',
                    color: ReferenceStyle.muted,
                    leading: SvgPicture.asset(
                      'assets/icons/profile.svg',
                      width: 18,
                      height: 18,
                      colorFilter: const ColorFilter.mode(
                        ReferenceStyle.muted,
                        BlendMode.srcIn,
                      ),
                    ),
                    label: '내 정보',
                    onTap: widget.loggingOut ? null : widget.onOpenMyPage,
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${widget.onboarding?.account?.nickname ?? '회원'}님, $_greeting',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: ReferenceStyle.text(22, 31, weight: FontWeight.w500),
        ),
      ],
    );
  }



  Widget _dayMark(DateTime day) {
    final selected = sameDate(day, model.selectedDate);
    final color = selected ? Colors.white : ReferenceStyle.blue;
    if (completedDay(day)) {
      return Icon(Icons.check_rounded, size: 15, color: color);
    }
    final label = sameDate(day, model.today)
        ? '오늘'
        : model.routineFor(day)?.rest == true
        ? '휴식'
        : null;
    if (label != null) {
      return Text(label, style: ReferenceStyle.text(11, 15, color: color));
    }
    return _planned(day)
        ? Icon(Icons.circle, size: 5, color: color)
        : const SizedBox(width: 5, height: 5);
  }

  Widget _routineSection() {
    final planned = model.planned(model.selectedDate);
    final items = model.routineItems;
    final done = _routineDoneCount;
    final nextItem = model.isToday
        ? items.where((e) => !_exerciseDone(e.exercise)).firstOrNull
        : null;
    final caption = sameDate(model.selectedDate, model.today)
        ? '오늘의 루틴'
        : '선택한 날짜의 루틴';
    final minutes = model.selectedRoutine?.minutes;
    return HomeSection(
      band: false,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    planned
                        ? '${model.selectedRoutine!.title} · ${items.length}종목'
                        : model.selectedRoutine == null
                        ? '일주일 운동 일정을 만들어 주세요'
                        : model.isToday
                        ? '오늘은 휴식일'
                        : '선택한 날은 휴식일',
                    style: ReferenceStyle.text(21, 30, weight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 6,
                    children: [
                      Text(
                        caption,
                        style: ReferenceStyle.text(
                          13,
                          20,
                          color: ReferenceStyle.muted,
                        ),
                      ),
                      if (minutes != null)
                        Text(
                          '$minutes분',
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
            _restButton(),
          ],
        ),
        const SizedBox(height: 12),
        if (planned) ...[
          if (done > 0) ...[
            HomeProgressBar(items.isEmpty ? 0 : done / items.length),
            const SizedBox(height: 6),
            Text(
              '$done / ${items.length}종목 완료',
              style: _text(13, color: ReferenceStyle.blue),
            ),
            const SizedBox(height: 8),
          ],
          for (final (i, item) in items.take(4).indexed)
            HomeExerciseRow(
              number: i + 1,
              name: HomeViewModel.exercises[item.exercise].name,
              detail: '${item.sets}세트 · ${item.reps}회',
              done: _exerciseDone(item.exercise),
              next: item == nextItem,
              showNextBadge: done > 0 && item == nextItem,
              onTap: () => _exerciseInfo(item.exercise),
            ),
          if (items.length > 4)
            TextButton(
              onPressed: _routine,
              child: Text('전체 ${items.length}종목 보기'),
            ),
          const SizedBox(height: 12),
          ReferenceButton(
            _routineDone
                ? '운동 완료 · 기록 보기'
                : !model.isToday
                ? '루틴 보기'
                : done > 0
                ? '이어서 운동하기'
                : '운동 시작',
            onPressed: !model.canWrite
                ? null
                : _routineDone
                ? _records
                : _routine,
          ),
        ] else if (model.selectedRoutine == null)
          ReferenceButton(
            '일정 만들기',
            onPressed: model.canWrite ? _editSchedule : null,
          )
        else
          ReferenceOutlineButton(
            '운동일로 변경',
            onPressed: model.canWrite
                ? (model.selectedRoutine?.rest == true && server != null
                      ? _releaseRest
                      : _editSchedule)
                : null,
          ),
      ],
    );
  }

  Future<void> _exerciseInfo(int index) async {
    final repository = widget.server?.exercises;
    final resolver = server?.manualExercises;
    if (repository == null || resolver == null) {
      await _routine();
      return;
    }
    if (_openingManual) return;
    setState(() => _openingManual = true);
    try {
      final exercise = await resolver.resolve(index);
      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => ExerciseDetailPage(
            repository: repository,
            id: exercise.id,
            workouts: widget.server?.workouts,
            onAccessRequired: widget.server?.onAccessRequired,
          ),
        ),
      );
      if (mounted) await _refresh();
    } catch (e) {
      if (mounted) {
        _info(
          '운동 정보를 열 수 없어요',
          e is StateError ? e.message.toString() : '잠시 후 다시 시도해 주세요.',
        );
      }
    } finally {
      if (mounted) setState(() => _openingManual = false);
    }
  }

  Widget _missionSection() {
    final busy = server != null && (server!.loading || server!.error != null);
    final days = server?.workoutDays ?? model.workoutDays;
    final left = math.max(0, 3 - days);
    return KeyedSubtree(
      key: const Key('home-mission'),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '이번 주 미션 · 주 3일 운동',
                    style: ReferenceStyle.text(16, 24, weight: FontWeight.w500),
                  ),
                ),
                Text(
                  busy ? '확인 중' : '${math.min(days, 3)} / 3',
                  style: ReferenceStyle.text(
                    14,
                    21,
                    color: days == 0 ? ReferenceStyle.muted : ReferenceStyle.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (server?.error != null)
              const SizedBox(height: 6)
            else
              HomeProgressBar(busy ? null : math.min(days / 3, 1)),
            if (!busy) ...[
              const SizedBox(height: 10),
              Text(
                left == 0
                    ? '이번 주 미션을 달성했어요.'
                    : '$left일 더 운동하면 이번 주 미션을 달성해요.',
                style: ReferenceStyle.text(13, 20, color: ReferenceStyle.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _routineCard(Widget child) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
    child: Material(
      key: const Key('home-routine-card'),
      color: homeTint,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: child,
    ),
  );

  Future<int?>? _dietKcal;
  Future<int?>? _postureIssues;
  int? _infoRevision;

  void _loadInfo() {
    if (_infoRevision == widget.refreshToken && _dietKcal != null) return;
    _infoRevision = widget.refreshToken;
    _dietKcal = widget.loadDietKcal?.call().catchError((_) => null);
    _postureIssues = widget.loadPostureIssues?.call().catchError((_) => -1);
  }

  Widget _infoTiles() {
    _loadInfo();
    Widget diet = const SizedBox.shrink();
    Widget posture = const SizedBox.shrink();
    if (widget.onOpenDiet != null) {
      diet = FutureBuilder<int?>(
        future: _dietKcal,
        builder: (context, s) => HomeInfoTile(
          key: const Key('home-tile-diet'),
          icon: Icons.restaurant_outlined,
          title: '맞춤 식단',
          value: s.connectionState != ConnectionState.done
              ? '불러오는 중'
              : s.data == null
              ? '식단 만들기'
              : '오늘 ${s.data}kcal',
          onTap: widget.onOpenDiet!,
        ),
      );
    }
    if (widget.onOpenCorrection != null) {
      posture = FutureBuilder<int?>(
        future: _postureIssues,
        builder: (context, s) {
          final n = s.data;
          final loading = s.connectionState != ConnectionState.done;
          return HomeInfoTile(
            key: const Key('home-tile-posture'),
            icon: Icons.accessibility_new_rounded,
            title: '자세 교정',
            value: loading
                ? '불러오는 중'
                : n == null
                ? '분석 후 확인'
                : n <= 0
                ? '자세별 스트레칭'
                : '$n개 개선 필요',
            warning: !loading && n != null && n > 0,
            onTap: widget.onOpenCorrection!,
          );
        },
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: diet),
          const SizedBox(width: 8),
          Expanded(child: posture),
        ],
      ),
    );
  }

  Widget _recordCard() => HomeSection(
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
          TextButton(onPressed: _records, child: const Text('보기')),
        ],
      ),
      Text(
        '${model.selectedDate.month}월 ${model.selectedDate.day}일',
        style: _text(12, color: ReferenceStyle.muted),
      ),
      const SizedBox(height: 8),
      Text(
        model.loading
            ? '기록을 불러오는 중이에요.'
            : !model.loaded
            ? '기록을 불러온 뒤 요약을 확인할 수 있어요.'
            : model.dayWorkouts.isEmpty
            ? '아직 완료한 운동이 없어요.'
            : '${model.doneCount}종목 · ${model.totalSets}세트 · 총 볼륨 ${model.volume.toStringAsFixed(0)}kg',
        style: _text(14),
      ),
    ],
  );
  bool get _mascotNews {
    final pool = _mascotPool();
    return pool != 'homeNoPlan' && pool != 'homePre' && pool != 'homeRest';
  }

  String _mascotPool() {
    final today = model.today;
    final days = server?.streak.$1 ?? 0;
    if (server?.error != null) return 'errServer';
    if (completedDay(today)) {
      if (days >= 30) return 'streak30';
      if (days == 7 || days == 14) return 'streak7';
      if (days >= 3) return 'streakRun';
      return 'homeDone';
    }
    if (days >= 3) return 'streakKeep';
    if (_planned(today)) return 'homePre';
    return model.routineFor(today) == null ? 'homeNoPlan' : 'homeRest';
  }

  bool _planned(DateTime date) => server?.planned(date) ?? model.planned(date);
  bool completedDay(DateTime day) => server == null
      ? model.completed.any((w) => sameDate(w.date, day))
      : server!.completedDates.contains(HomeViewModel.dateKey(day));
  Widget _refreshable(Widget child) => server == null
      ? child
      : RefreshIndicator(onRefresh: _refresh, child: child);
}

class _WorkoutPreviewForm extends StatefulWidget {
  const _WorkoutPreviewForm({required this.model, required this.exercise});
  final HomeViewModel model;
  final PreviewExercise exercise;
  @override
  State<_WorkoutPreviewForm> createState() => _WorkoutPreviewFormState();
}

class _WorkoutPreviewFormState extends State<_WorkoutPreviewForm> {
  final form = GlobalKey<FormState>();
  final weight = TextEditingController();
  late final TextEditingController reps, sets;
  @override
  void initState() {
    super.initState();
    final active = widget.model.active;
    reps = TextEditingController(
      text:
          '${active != null && active.reps > 0 ? active.reps : widget.exercise.reps}',
    );
    sets = TextEditingController(
      text:
          '${active != null && active.sets > 0 ? active.sets : widget.exercise.sets}',
    );
  }

  @override
  void dispose() {
    weight.dispose();
    reps.dispose();
    sets.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.model,
    builder: (context, _) => widget.model.active == null
        ? SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('진행 중인 운동이 종료되었어요.'),
                  const SizedBox(height: 12),
                  const Text('6시간이 지난 운동은 자동 중단되고 집계에서 제외됩니다.'),
                  const SizedBox(height: 16),
                  DialogActions([
                    DialogChoice(
                      child: const Text('닫기'),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ]),
                ],
              ),
            ),
          )
        : SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  0,
                  24,
                  24 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Form(
                  key: form,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.exercise.name,
                        style: ReferenceStyle.text(
                          20,
                          30,
                          weight: FontWeight.w500,
                        ),
                      ),
                      for (final item in [
                        ('무게(kg)', weight, true),
                        ('횟수', reps, false),
                        ('세트 수', sets, false),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TextFormField(
                            key: Key('preview-${item.$1}'),
                            controller: item.$2,
                            keyboardType: TextInputType.numberWithOptions(
                              decimal: item.$3,
                            ),
                            decoration: InputDecoration(
                              labelText: item.$1,
                              hintText: item.$3 ? '0 (맨몸 운동)' : null,
                            ),
                            validator: (value) {
                              if (item.$3) {
                                return HomeViewModel.parseWeight(value ?? '') ==
                                        null
                                    ? '무게는 0~500kg으로 입력해 주세요.'
                                    : null;
                              }
                              final max = item.$1 == '세트 수' ? 20 : 100;
                              return HomeViewModel.parseCount(
                                        value ?? '',
                                        max,
                                      ) ==
                                      null
                                  ? '1~$max 범위의 정수로 입력해 주세요.'
                                  : null;
                            },
                          ),
                        ),
                      if (widget.model.error != null)
                        Text(
                          widget.model.error!,
                          style: ReferenceStyle.text(12, 18, color: Colors.red),
                        ),
                      ReferenceButton(
                        '종목 완료',
                        busy: widget.model.busy,
                        onPressed: !widget.model.canWrite
                            ? null
                            : () async {
                                if (!form.currentState!.validate()) return;
                                if (await widget.model.complete(
                                      HomeViewModel.parseWeight(weight.text)!,
                                      HomeViewModel.parseCount(reps.text, 100)!,
                                      HomeViewModel.parseCount(sets.text, 20)!,
                                    ) &&
                                    context.mounted) {
                                  Navigator.pop(context);
                                }
                              },
                      ),
                      TextButton(
                        onPressed: widget.model.canWrite
                            ? () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('진행 중인 운동을 취소할까요?'),
                                    content: const Text(
                                      '현재 진행 중인 기록만 취소합니다. 이미 완료한 운동 기록은 유지됩니다.',
                                    ),
                                    actions: [
                                      DialogActions([
                                          DialogChoice(child: const Text('계속 운동하기'), onPressed: () =>
                                            Navigator.pop(context, false)),
                                          DialogChoice(child: const Text('운동 취소'), onPressed: () =>
                                            Navigator.pop(context, true), primary: true),
                                      ]),
                                    ],
                                  ),
                                );
                                if (confirmed == true &&
                                    await widget.model.cancelActive() &&
                                    context.mounted) {
                                  Navigator.pop(context);
                                }
                              }
                            : null,
                        child: const Text('운동 취소'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
  );
}
