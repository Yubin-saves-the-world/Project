import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_contract.dart';
import '../../../../ui/core/theme/app_colors.dart';
import '../../../../ui/core/widgets/api_load_view.dart';
import '../../../../ui/core/widgets/design_reference_page.dart';
import '../../../../ui/core/widgets/management_page.dart';
import '../../data/models/body_profile.dart';

class ProfileHistoryEntry {
  const ProfileHistoryEntry({required this.profile, required this.measuredAt});

  final BodyProfile profile;
  final DateTime? measuredAt;

  factory ProfileHistoryEntry.fromJson(Map<String, dynamic> j) => ProfileHistoryEntry(
    profile: BodyProfile.fromJson(j),
    measuredAt: DateTime.tryParse(j['measured_at'] as String? ?? '')?.toLocal(),
  );
}

class ProfileHistoryPage extends StatelessWidget {
  const ProfileHistoryPage({super.key, required this.api});

  final ApiClient api;

  Future<List<ProfileHistoryEntry>> _load() async {
    final json = await api.send('GET', '${ApiContract.profileHistory}?page=1&page_size=50');
    return [
      for (final e in json!['items'] as List)
        ProfileHistoryEntry.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
  }

  static String _number(double n) => n == n.roundToDouble() ? '${n.toInt()}' : n.toStringAsFixed(1);

  static String _date(DateTime? d) =>
      d == null ? '' : '${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => ManagementPage(
    title: '신체정보 기록',
    body: ApiLoadView<List<ProfileHistoryEntry>>(
      load: _load,
      builder: (context, items, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          if (items.isEmpty)
            const EmptyNote('아직 저장한 신체정보가 없어요.')
          else ...[
            Text(
              '저장할 때마다 기록이 쌓여요. 최근 기록이 위에 있어요.',
              style: ReferenceStyle.text(13, 20, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            InfoCard(
              children: [
                for (var i = 0; i < items.length; i++)
                  _EntryRow(
                    date: _date(items[i].measuredAt),
                    summary:
                        '${_number(items[i].profile.heightCm)}cm · ${_number(items[i].profile.weightKg)}kg · ${items[i].profile.age}세',
                    detail:
                        '${items[i].profile.goalType.label} · 주 ${items[i].profile.weeklyFrequency}회 · ${items[i].profile.experienceLevel.label}',
                    change: i + 1 < items.length
                        ? items[i].profile.weightKg - items[i + 1].profile.weightKg
                        : null,
                  ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.date, required this.summary, required this.detail, this.change});

  final String date;
  final String summary;
  final String detail;
  final double? change;

  @override
  Widget build(BuildContext context) {
    final delta = change;
    final deltaText = delta == null || delta.abs() < 0.05
        ? null
        : '${delta > 0 ? '+' : ''}${delta.toStringAsFixed(1)}kg';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(date, style: ReferenceStyle.text(12, 18, color: AppColors.muted)),
                const SizedBox(height: 2),
                Text(summary, style: ReferenceStyle.text(15, 22, weight: FontWeight.w500)),
                Text(detail, style: ReferenceStyle.text(13, 20, color: AppColors.muted)),
              ],
            ),
          ),
          if (deltaText != null)
            Text(deltaText, style: ReferenceStyle.text(13, 20, color: AppColors.primary)),
        ],
      ),
    );
  }
}
