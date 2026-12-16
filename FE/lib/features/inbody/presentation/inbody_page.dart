import '../../../ui/core/widgets/dialog_actions.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_contract.dart';
import '../../../ui/core/theme/app_colors.dart';
import '../../../ui/core/widgets/api_load_view.dart';
import '../../../ui/core/widgets/design_reference_page.dart';
import '../../../ui/core/widgets/management_page.dart';
import '../data/inbody_models.dart';
import '../data/text_recognizer.dart';
import 'inbody_edit_page.dart';

class InbodyPage extends StatefulWidget {
  const InbodyPage({
    super.key,
    required this.api,
    this.recognizer = const DeviceTextRecognizer(),
    this.pickImage = pickInbodyImage,
  });

  final ApiClient api;
  final TextRecognizer recognizer;
  final InbodyImagePicker pickImage;

  @override
  State<InbodyPage> createState() => _InbodyPageState();
}

class _InbodyPageState extends State<InbodyPage> {
  int _revision = 0;

  Future<List<InbodyRecord>> _load() async {
    final json = await widget.api.send(
      'GET',
      '${ApiContract.inbody}?page=1&page_size=50',
    );
    return [
      for (final e in json!['items'] as List)
        InbodyRecord.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
  }

  Future<void> _add() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => InbodyEditPage(
          api: widget.api,
          recognizer: widget.recognizer,
          pickImage: widget.pickImage,
        ),
      ),
    );
    if (saved == true && mounted) {
      setState(() => _revision++);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('인바디 기록을 저장했어요.')));
    }
  }

  Future<void> _open(InbodyRecord r) async {
    final deleted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _InbodyDetailSheet(api: widget.api, record: r),
    );
    if (deleted == true && mounted) setState(() => _revision++);
  }

  @override
  Widget build(BuildContext context) => ManagementPage(
    title: '인바디',
    body: ApiLoadView<List<InbodyRecord>>(
      key: ValueKey(_revision),
      load: _load,
      builder: (context, items, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(
            '인바디 수치는 식단 칼로리, 추천 루틴, 체형 분석 결과, AI 코치에 함께 반영돼요.',
            style: ReferenceStyle.text(13, 20, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          ReferenceButton(
            '새 측정 기록하기',
            key: const Key('inbody-add'),
            onPressed: _add,
          ),
          if (items.isEmpty)
            const EmptyNote('아직 인바디 기록이 없어요.\n결과지를 찍어 올리면 수치를 자동으로 읽어요.')
          else ...[
            const SectionLabel('최근 측정'),
            _LatestCard(
              latest: items.first,
              previous: items.length > 1 ? items[1] : null,
            ),
            const SectionLabel('전체 기록'),
            InfoCard(
              children: [
                for (final r in items)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    title: Text(
                      r.dateLabel,
                      style: ReferenceStyle.text(
                        15,
                        22,
                        weight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      [
                        '${inbodyNumber(r.weightKg)}kg',
                        if (r.skeletalMuscleKg != null)
                          '골격근 ${inbodyNumber(r.skeletalMuscleKg!)}kg',
                        if (r.bodyFatPercent != null)
                          '체지방 ${inbodyNumber(r.bodyFatPercent!)}%',
                      ].join(' · '),
                      style: ReferenceStyle.text(
                        13,
                        20,
                        color: AppColors.muted,
                      ),
                    ),
                    trailing: r.hasPhoto
                        ? const Icon(
                            Icons.image_outlined,
                            size: 20,
                            color: AppColors.muted,
                          )
                        : null,
                    onTap: () => _open(r),
                  ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

class _LatestCard extends StatelessWidget {
  const _LatestCard({required this.latest, this.previous});

  final InbodyRecord latest;
  final InbodyRecord? previous;

  Widget _metric(
    String label,
    num? value,
    String unit,
    num? before, {
    bool lowerIsBetter = false,
  }) {
    String? delta;
    Color color = AppColors.muted;
    if (value != null && before != null) {
      final d = value - before;
      if (d.abs() >= 0.05) {
        delta =
            '${d > 0 ? '+' : ''}${inbodyNumber(double.parse(d.toStringAsFixed(1)))}';
        color = (d < 0) == lowerIsBetter ? AppColors.primary : AppColors.muted;
      }
    }
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: ReferenceStyle.text(12, 18, color: AppColors.muted),
          ),
          const SizedBox(height: 2),
          Text(
            value == null ? '-' : '${inbodyNumber(value)}$unit',
            style: ReferenceStyle.text(18, 26, weight: FontWeight.w500),
          ),
          Text(delta ?? ' ', style: ReferenceStyle.text(12, 18, color: color)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => InfoCard(
    padding: const EdgeInsets.all(16),
    children: [
      Text(
        '${latest.dateLabel} 측정${previous == null ? '' : ' · 지난 기록(${previous!.dateLabel})과 비교'}',
        style: ReferenceStyle.text(13, 20, color: AppColors.muted),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          _metric(
            '체중',
            latest.weightKg,
            'kg',
            previous?.weightKg,
            lowerIsBetter: true,
          ),
          _metric(
            '골격근량',
            latest.skeletalMuscleKg,
            'kg',
            previous?.skeletalMuscleKg,
          ),
          _metric(
            '체지방률',
            latest.bodyFatPercent,
            '%',
            previous?.bodyFatPercent,
            lowerIsBetter: true,
          ),
        ],
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          _metric('기초대사량', latest.bmrKcal, 'kcal', previous?.bmrKcal),
          _metric(
            '내장지방',
            latest.visceralFatLevel,
            '',
            previous?.visceralFatLevel,
            lowerIsBetter: true,
          ),
          _metric('인바디 점수', latest.inbodyScore, '점', previous?.inbodyScore),
        ],
      ),
    ],
  );
}

class _InbodyDetailSheet extends StatefulWidget {
  const _InbodyDetailSheet({required this.api, required this.record});

  final ApiClient api;
  final InbodyRecord record;

  @override
  State<_InbodyDetailSheet> createState() => _InbodyDetailSheetState();
}

class _InbodyDetailSheetState extends State<_InbodyDetailSheet> {
  Future<Uint8List>? _photo;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    if (widget.record.hasPhoto) {
      _photo = widget.api.download(ApiContract.inbodyPhoto(widget.record.id));
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('이 기록을 삭제할까요?'),
        content: const Text('결과지 사진도 함께 삭제돼요.'),
        actions: [
          DialogActions([
            DialogChoice(
              child: const Text('취소'),
              onPressed: () => Navigator.pop(context, false),
            ),
            DialogChoice(
              child: const Text('삭제'),
              onPressed: () => Navigator.pop(context, true),
              primary: true,
            ),
          ]),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _deleting = true);
    try {
      await widget.api.send(
        'DELETE',
        ApiContract.inbodyRecord(widget.record.id),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    String? v(num? x, String unit) =>
        x == null ? null : '${inbodyNumber(x)}$unit';
    final rows = <(String, String?)>[
      ('체중', v(r.weightKg, 'kg')),
      ('골격근량', v(r.skeletalMuscleKg, 'kg')),
      ('체지방량', v(r.bodyFatKg, 'kg')),
      ('체지방률', v(r.bodyFatPercent, '%')),
      ('제지방량', v(r.leanMassKg, 'kg')),
      ('기초대사량', v(r.bmrKcal, 'kcal')),
      ('내장지방 레벨', v(r.visceralFatLevel, '')),
      ('인바디 점수', v(r.inbodyScore, '점')),
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${r.dateLabel} 인바디',
              style: ReferenceStyle.text(20, 28, weight: FontWeight.w500),
            ),
            Text(
              r.fromPhoto ? '결과지에서 읽은 뒤 확인한 값' : '직접 입력한 값',
              style: ReferenceStyle.text(13, 20, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            for (final (label, value) in rows)
              if (value != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(label, style: ReferenceStyle.text(15, 22)),
                      ),
                      Text(
                        value,
                        style: ReferenceStyle.text(
                          15,
                          22,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
            if (_photo != null) ...[
              const SizedBox(height: 12),
              FutureBuilder<Uint8List>(
                future: _photo,
                builder: (context, s) => s.hasData
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: InteractiveViewer(
                          child: Image.memory(s.data!, fit: BoxFit.contain),
                        ),
                      )
                    : s.hasError
                    ? Text(
                        '결과지 사진을 불러오지 못했어요.',
                        style: ReferenceStyle.text(
                          13,
                          20,
                          color: AppColors.error,
                        ),
                      )
                    : const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ),
                      ),
              ),
            ],
            const SizedBox(height: 16),
            TextButton(
              key: const Key('inbody-delete'),
              onPressed: _deleting ? null : _delete,
              child: const Text('이 기록 삭제'),
            ),
          ],
        ),
      ),
    );
  }
}
