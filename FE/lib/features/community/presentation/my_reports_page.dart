import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_contract.dart';
import '../../../ui/core/theme/app_colors.dart';
import '../../../ui/core/widgets/api_load_view.dart';
import '../../../ui/core/widgets/design_reference_page.dart';
import '../../../ui/core/widgets/management_page.dart';

const _targets = {'post': '게시글', 'comment': '댓글'};
const _reasons = {'spam': '스팸·광고', 'abuse': '욕설·괴롭힘', 'inappropriate': '부적절한 내용', 'other': '기타'};
const _statuses = {'pending': '검토 중', 'resolved': '처리 완료', 'rejected': '반려'};

class MyReport {
  const MyReport({required this.target, required this.reason, required this.status, this.detail, this.createdAt});

  final String target;
  final String reason;
  final String status;
  final String? detail;
  final DateTime? createdAt;

  factory MyReport.fromJson(Map<String, dynamic> j) => MyReport(
    target: j['target_type'] as String,
    reason: j['reason'] as String,
    status: j['status'] as String,
    detail: j['detail'] as String?,
    createdAt: DateTime.tryParse(j['created_at'] as String? ?? '')?.toLocal(),
  );
}

class MyReportsPage extends StatelessWidget {
  const MyReportsPage({super.key, required this.api});

  final ApiClient api;

  Future<List<MyReport>> _load() async {
    final json = await api.send('GET', '${ApiContract.reports}?page=1&page_size=50');
    return [
      for (final e in json!['items'] as List) MyReport.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
  }

  @override
  Widget build(BuildContext context) => ManagementPage(
    title: '내 신고 내역',
    body: ApiLoadView<List<MyReport>>(
      load: _load,
      builder: (context, items, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          if (items.isEmpty)
            const EmptyNote('신고한 내역이 없어요.')
          else
            InfoCard(
              children: [
                for (final r in items)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_targets[r.target] ?? r.target} · ${_reasons[r.reason] ?? r.reason}',
                                style: ReferenceStyle.text(15, 22),
                              ),
                              if (r.detail != null && r.detail!.isNotEmpty)
                                Text(
                                  r.detail!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: ReferenceStyle.text(13, 20, color: AppColors.muted),
                                ),
                              if (r.createdAt != null)
                                Text(
                                  '${r.createdAt!.year}.${r.createdAt!.month}.${r.createdAt!.day}',
                                  style: ReferenceStyle.text(12, 18, color: AppColors.muted),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          _statuses[r.status] ?? r.status,
                          style: ReferenceStyle.text(
                            13,
                            20,
                            color: r.status == 'pending' ? AppColors.muted : AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    ),
  );
}
