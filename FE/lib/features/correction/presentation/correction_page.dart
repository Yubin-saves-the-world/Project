import 'package:flutter/material.dart';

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

class CorrectionExercise {
  const CorrectionExercise({
    required this.id,
    required this.issue,
    required this.name,
    required this.amount,
    this.method,
  });

  final int id;
  final String issue;
  final String name;
  final String amount;
  final String? method;

  String get issueLabel => correctionIssues[issue] ?? issue;

  factory CorrectionExercise.fromJson(Map<String, dynamic> j) => CorrectionExercise(
    id: j['correction_id'] as int,
    issue: j['target_issue'] as String,
    name: j['name'] as String,
    amount: j['duration_or_reps'] as String,
    method: j['method'] as String?,
  );
}

class CorrectionPage extends StatefulWidget {
  const CorrectionPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<CorrectionPage> createState() => _CorrectionPageState();
}

class _CorrectionPageState extends State<CorrectionPage> {
  String? _issue;

  Future<List<CorrectionExercise>> _load() async {
    final query = _issue == null ? '' : '?target_issue=$_issue';
    final json = await widget.api.send('GET', '${ApiContract.correctionExercises}$query');
    return [
      for (final e in json!['items'] as List)
        CorrectionExercise.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
  }

  @override
  Widget build(BuildContext context) => ManagementPage(
    title: '교정 운동',
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Row(
            children: [
              _chip(null, '내 분석 기준'),
              for (final e in correctionIssues.entries) _chip(e.key, e.value),
            ],
          ),
        ),
        Expanded(
          child: ApiLoadView<List<CorrectionExercise>>(
            key: ValueKey(_issue),
            load: _load,
            builder: (context, items, _) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                if (items.isEmpty)
                  EmptyNote(
                    _issue == null
                        ? '최근 분석에서 주의가 필요한 자세가 없어요.\n위에서 항목을 골라 운동을 볼 수 있어요.'
                        : '등록된 교정 운동이 없어요.',
                  )
                else
                  InfoCard(
                    children: [
                      for (final c in items)
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          title: Text(c.name, style: ReferenceStyle.text(15, 22, weight: FontWeight.w500)),
                          subtitle: Text(
                            '${c.issueLabel} · ${c.amount}',
                            style: ReferenceStyle.text(13, 20, color: AppColors.muted),
                          ),
                          trailing: const AppIcon(Icons.chevron_right_rounded, size: 18, color: AppColors.muted),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => CorrectionDetailPage(api: widget.api, id: c.id),
                            ),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 16),
                Text(
                  '의료적 처방이 아닌 일반적인 자세 개선 운동이에요. 통증이 있으면 멈추고 전문가와 상담하세요.',
                  style: ReferenceStyle.text(12, 18, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _chip(String? value, String label) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: _issue == value,
      selectedColor: AppColors.primarySoft,
      onSelected: (_) => setState(() => _issue = value),
    ),
  );
}

class CorrectionDetailPage extends StatelessWidget {
  const CorrectionDetailPage({super.key, required this.api, required this.id});

  final ApiClient api;
  final int id;

  @override
  Widget build(BuildContext context) => ManagementPage(
    title: '교정 운동',
    body: ApiLoadView<CorrectionExercise>(
      load: () async => CorrectionExercise.fromJson(
        (await api.send('GET', ApiContract.correctionExercise(id)))!,
      ),
      builder: (context, c, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(c.name, style: ReferenceStyle.text(22, 30, weight: FontWeight.w500)),
          const SizedBox(height: 6),
          Text('${c.issueLabel} · ${c.amount}', style: ReferenceStyle.text(14, 21, color: AppColors.muted)),
          const SectionLabel('하는 방법'),
          InfoCard(
            padding: const EdgeInsets.all(16),
            children: [Text(c.method ?? '', style: ReferenceStyle.text(15, 24))],
          ),
        ],
      ),
    ),
  );
}
