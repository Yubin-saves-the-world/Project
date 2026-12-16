import '../../../../ui/core/widgets/app_icon.dart';
import '../../../../ui/core/widgets/edit_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../analysis_form_controller.dart';
import '../../../../ui/core/widgets/design_reference_page.dart';
import '../../../photos/data/models/selected_photo.dart';
import '../../../photos/presentation/widgets/photo_input_field.dart';
import '../../data/models/analysis_input.dart';

class OnboardingAnalysisPage extends StatefulWidget {
  const OnboardingAnalysisPage({
    super.key,
    required this.model,
    required this.onCompleted,
    this.onSelectGoal,
    this.goalCaption,
    this.goalTitle = '목표 체형 사진',
    this.supportsText = true,
    this.topAction,
    this.notice,
    this.onBack,
    this.showBack = true,
  });
  final AnalysisFormController model;
  final VoidCallback onCompleted;
  final VoidCallback? onSelectGoal;
  final String? goalCaption;
  final String goalTitle;
  final bool supportsText;
  final Widget? topAction, notice;
  final VoidCallback? onBack;
  final bool showBack;
  @override
  State<OnboardingAnalysisPage> createState() => _OnboardingAnalysisPageState();
}

class _OnboardingAnalysisPageState extends State<OnboardingAnalysisPage> {
  late final TextEditingController _text;
  AnalysisFormController get model => widget.model;
  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: model.analysis.text);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _select(PhotoSlot slot) async {
    final source = await showModalBottomSheet<PhotoSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const AppIcon(Icons.camera_alt_outlined),
              title: const Text('카메라로 촬영'),
              onTap: () => Navigator.pop(context, PhotoSource.camera),
            ),
            ListTile(
              leading: const AppIcon(Icons.photo_library_outlined),
              title: const Text('앨범에서 선택'),
              onTap: () => Navigator.pop(context, PhotoSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source != null && mounted) await model.pickPhoto(slot, source);
  }

  Future<void> _photos({bool goal = false}) async {
    if (!goal) model.setMethod(AnalysisMethod.photo);
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => AnimatedBuilder(
          animation: model,
          builder: (context, _) => PopScope(
            canPop: !model.busy,
            child: Scaffold(
              appBar: AppBar(
                title: Text(goal ? '목표 체형 사진' : '분석할 사진'),
                centerTitle: true,
                leading: IconButton(
                  tooltip: '뒤로가기',
                  onPressed: model.busy ? null : () => Navigator.pop(context),
                  icon: const AppIcon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 20,
                  ),
                ),
              ),
              body: SafeArea(
                top: false,
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final slot
                                in goal
                                    ? [PhotoSlot.goal]
                                    : [PhotoSlot.front, PhotoSlot.side])
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: LayoutBuilder(
                                  builder: (context, constraints) =>
                                      PhotoInputField(
                                        key: Key('${slot.name}-photo'),
                                        label: switch (slot) {
                                          PhotoSlot.front => '정면',
                                          PhotoSlot.side => '측면',
                                          PhotoSlot.goal => '목표 체형',
                                        },
                                        height: constraints.maxWidth,
                                        adaptToPhoto: true,
                                        fit: BoxFit.contain,
                                        photo: model.photoFor(slot),
                                        requiredPhoto: slot == PhotoSlot.front,
                                        enabled:
                                            model.bodyPhotoAgreed &&
                                            !model.busy,
                                        onSelect: () => _select(slot),
                                        onRemove: () => model.removePhoto(slot),
                                      ),
                                ),
                              ),
                            if (model.error != null)
                              Text(
                                model.error!,
                                style: ReferenceStyle.text(
                                  12,
                                  18,
                                  color: Colors.red,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                      child: ReferenceButton(
                        '확인',
                        onPressed: model.busy
                            ? null
                            : () => Navigator.pop(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _description() async {
    model.setMethod(AnalysisMethod.text);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              0,
              24,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '몸 상태 메모',
                  style: ReferenceStyle.text(20, 28, weight: FontWeight.w500),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('analysis-text'),
                  controller: _text,
                  maxLength: 500,
                  maxLines: 5,
                  onChanged: model.setText,
                  decoration: const InputDecoration(
                    hintText: '체형이나 자세에 대한 고민을 적어 주세요.',
                  ),
                ),
                const SizedBox(height: 16),
                ReferenceButton('확인', onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _finish() async {
    FocusScope.of(context).unfocus();
    if (await model.finish(prepareAnalysis: true) && mounted) {
      widget.onCompleted();
    }
  }

  Widget _svg(String id, double w, double h) =>
      SvgPicture.asset('assets/icons/figma/figma-$id.svg', width: w, height: h);
  Widget _card({required bool photo}) {
    final selected =
        model.analysis.method ==
        (photo ? AnalysisMethod.photo : AnalysisMethod.text);
    return InkWell(
      key: Key(photo ? 'analysis-photo-method' : 'analysis-text-method'),
      onTap: model.busy ? null : () => photo ? _photos() : _description(),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 96),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? ReferenceStyle.blue : ReferenceStyle.border,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selected ? ReferenceStyle.blue : ReferenceStyle.border,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Center(
                child: photo
                    ? SvgPicture.asset(
                        'assets/icons/figma/figma-521_55.svg',
                        width: 16.9,
                        height: 14.2,
                        colorFilter: ColorFilter.mode(
                          selected ? Colors.white : ReferenceStyle.muted,
                          BlendMode.srcIn,
                        ),
                      )
                    : EditIcon(
                        size: 14.9,
                        color: selected ? Colors.white : ReferenceStyle.muted,
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 13,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        photo ? '사진으로 분석' : '몸 상태 메모',
                        style: ReferenceStyle.text(
                          16,
                          24,
                          weight: FontWeight.w500,
                        ),
                      ),
                      if (photo)
                        Container(
                          width: 30,
                          height: 20,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: ReferenceStyle.blue,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            '추천',
                            style: ReferenceStyle.text(
                              9,
                              14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    photo
                        ? (model.analysis.front != null
                              ? '정면 사진 선택됨 · 눌러서 확인하기'
                              : '정면·측면 사진으로 좌우 균형까지 측정해요')
                        : (model.analysis.text.isNotEmpty
                              ? '몸 상태 입력됨 · 눌러서 수정하기'
                              : '측정 없이 적어 두면 인공지능 코치가 참고해요'),
                    style: ReferenceStyle.text(
                      12,
                      18,
                      color: ReferenceStyle.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _guide() => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: ReferenceStyle.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '촬영 가이드',
          style: ReferenceStyle.text(14, 21, weight: FontWeight.w500),
        ),
        const SizedBox(height: 12),
        for (final text in [
          '머리부터 발끝까지 전신이 나오게',
          '밝은 곳, 단색 벽 앞에서',
          '몸선이 보이는 옷으로',
        ])
          Padding(
            padding: EdgeInsets.only(bottom: text == '몸선이 보이는 옷으로' ? 0 : 12),
            child: Row(
              children: [
                Text(
                  '✓',
                  style: ReferenceStyle.text(
                    14,
                    21,
                    color: ReferenceStyle.blue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(text, style: ReferenceStyle.text(12, 18))),
              ],
            ),
          ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => ReferencePage(
    scrollFooter: true,
    backAsset: widget.showBack ? 'figma-655_782.svg' : null,
    footer: ReferenceButton(
      model.analysis.method == AnalysisMethod.text ? '메모 저장' : '분석 시작',
      onPressed: _finish,
      busy: model.busy,
    ),
    onBack: model.busy ? null : widget.onBack ?? model.back,
    builder: (context, width, height) => SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: widget.showBack || widget.topAction != null ? 64 : 24,
            child: widget.topAction == null
                ? null
                : Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 24),
                      child: widget.topAction,
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _card(photo: true),
                const SizedBox(height: 15),
                _card(photo: false),
                const SizedBox(height: 15),
                if (model.analysis.method == AnalysisMethod.photo)
                  _guide()
                else
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: ReferenceStyle.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '작성 안내',
                          style: ReferenceStyle.text(
                            14,
                            21,
                            weight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '평소 자세, 불편한 부위, 개선하고 싶은 점을 적어 주세요. 메모로는 체형을 측정하지 않으며, 하루 분석 횟수에 포함돼요.',
                          style: ReferenceStyle.text(
                            12,
                            18,
                            color: ReferenceStyle.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 15),
                InkWell(
                  onTap: model.busy
                      ? null
                      : widget.onSelectGoal ?? () => _photos(goal: true),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 86),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: ReferenceStyle.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.goalTitle,
                                style: ReferenceStyle.text(
                                  14,
                                  21,
                                  weight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.goalCaption ??
                                    (model.analysis.goal == null
                                        ? '되고 싶은 몸 사진을 올리면 반영돼요 (선택)'
                                        : '목표 사진 선택됨 · 눌러서 확인하기'),
                                style: ReferenceStyle.text(
                                  11,
                                  17,
                                  color: ReferenceStyle.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: ReferenceStyle.border,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: SizedBox(
                              width: 13,
                              height: 13,
                              child: Stack(
                                children: [
                                  Positioned(
                                    left: 5.6,
                                    child: _svg('521_98', 2, 13),
                                  ),
                                  Positioned(
                                    top: 5.6,
                                    child: _svg('521_99', 13, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                if (widget.notice != null) widget.notice!,
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: model.error == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            model.error!,
                            style: ReferenceStyle.text(
                              12,
                              18,
                              color: Colors.red,
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
