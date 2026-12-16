import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_contract.dart';
import '../../../ui/core/theme/app_colors.dart';
import '../../../ui/core/widgets/api_load_view.dart';
import '../../../ui/core/widgets/design_reference_page.dart';
import '../../../ui/core/widgets/management_page.dart';

const _categories = {'food': '식품', 'supplement': '보충제', 'equipment': '운동용품'};

class PartnerProduct {
  const PartnerProduct({
    required this.name,
    required this.partner,
    required this.category,
    required this.link,
    required this.isAd,
    this.price,
    this.kcal,
    this.protein,
  });

  final String name;
  final String partner;
  final String category;
  final String link;
  final bool isAd;
  final int? price;
  final int? kcal;
  final int? protein;

  factory PartnerProduct.fromJson(Map<String, dynamic> j) {
    final n = j['nutrition'] as Map?;
    return PartnerProduct(
      name: j['name'] as String,
      partner: j['partner_name'] as String,
      category: j['category'] as String,
      link: j['link_url'] as String,
      isAd: j['is_ad_labeled'] == true,
      price: j['price'] as int?,
      kcal: n?['kcal'] as int?,
      protein: n?['protein_g'] as int?,
    );
  }
}

class Mission {
  const Mission({
    required this.title,
    required this.reward,
    required this.endsAt,
    required this.current,
    required this.target,
    required this.percent,
    required this.completed,
  });

  final String title;
  final String? reward;
  final DateTime? endsAt;
  final int current;
  final int target;
  final int percent;
  final bool completed;
}

class PartnerData {
  const PartnerData({required this.mission, required this.products});

  final Mission? mission;
  final List<PartnerProduct> products;
}

class PartnerPage extends StatelessWidget {
  const PartnerPage({super.key, required this.api});

  final ApiClient api;

  Future<Mission?> _mission() async {
    try {
      final m = (await api.send('GET', ApiContract.currentMission))!;
      final p = (await api.send('GET', ApiContract.missionProgress(m['mission_id'] as int)))!;
      return Mission(
        title: m['title'] as String,
        reward: m['reward_title'] as String?,
        endsAt: DateTime.tryParse(m['ends_at'] as String? ?? '')?.toLocal(),
        current: p['current'] as int,
        target: p['target'] as int,
        percent: p['percent'] as int,
        completed: p['completed'] == true,
      );
    } on ApiRequestError catch (e) {
      if (e.failure.code == 'NO_ACTIVE_MISSION') return null;
      rethrow;
    }
  }

  Future<PartnerData> _load() async {
    final mission = await _mission();
    final json = await api.send('GET', '${ApiContract.partnerProducts}?page=1&page_size=50');
    return PartnerData(
      mission: mission,
      products: [
        for (final e in json!['items'] as List)
          PartnerProduct.fromJson(Map<String, dynamic>.from(e as Map)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ManagementPage(
    title: '제휴 혜택',
    body: ApiLoadView<PartnerData>(
      load: _load,
      builder: (context, data, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          const SectionLabel('진행 중인 미션'),
          if (data.mission == null)
            const InfoCard(
              padding: EdgeInsets.all(16),
              children: [Text('지금 진행 중인 미션이 없어요.')],
            )
          else
            _MissionCard(mission: data.mission!),
          const SectionLabel('제휴 상품'),
          if (data.products.isEmpty)
            const EmptyNote('지금 볼 수 있는 제휴 상품이 없어요.')
          else
            InfoCard(
              children: [
                for (final p in data.products)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    title: Text(
                      '${p.isAd ? '[광고·제휴] ' : ''}${p.name}',
                      style: ReferenceStyle.text(15, 22),
                    ),
                    subtitle: Text(
                      [
                        p.partner,
                        _categories[p.category] ?? p.category,
                        if (p.price != null) '${p.price}원',
                        if (p.kcal != null) '${p.kcal}kcal',
                        if (p.protein != null) '단백질 ${p.protein}g',
                      ].join(' · '),
                      style: ReferenceStyle.text(13, 20, color: AppColors.muted),
                    ),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.muted),
                    onTap: () => launchUrl(Uri.parse(p.link), mode: LaunchMode.externalApplication),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          Text(
            '상품 링크는 제휴사 사이트로 연결돼요. 미션 보상 쿠폰은 상점의 내 쿠폰에서 볼 수 있어요.',
            style: ReferenceStyle.text(12, 18, color: AppColors.muted),
          ),
        ],
      ),
    ),
  );
}

class _MissionCard extends StatelessWidget {
  const _MissionCard({required this.mission});

  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final end = mission.endsAt;
    return InfoCard(
      padding: const EdgeInsets.all(16),
      children: [
        Text(mission.title, style: ReferenceStyle.text(16, 24, weight: FontWeight.w500)),
        if (mission.reward != null)
          Text('보상: ${mission.reward}', style: ReferenceStyle.text(13, 20, color: AppColors.muted)),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (mission.percent / 100).clamp(0, 1).toDouble(),
            minHeight: 8,
            backgroundColor: AppColors.soft,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          mission.completed
              ? '달성했어요!'
              : '${mission.current} / ${mission.target}회${end == null ? '' : ' · ${end.month}월 ${end.day}일까지'}',
          style: ReferenceStyle.text(13, 20, color: mission.completed ? AppColors.primary : AppColors.muted),
        ),
      ],
    );
  }
}
