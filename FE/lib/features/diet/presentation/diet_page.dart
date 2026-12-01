import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_contract.dart';
import '../../../ui/core/theme/app_colors.dart';
import '../../../ui/core/widgets/api_load_view.dart';
import '../../../ui/core/widgets/design_reference_page.dart';
import '../../../ui/core/widgets/management_page.dart';

const _mealLabels = {'breakfast': '아침', 'lunch': '점심', 'dinner': '저녁', 'snack': '간식'};

class DietItem {
  const DietItem({required this.food, required this.amount, required this.kcal, this.productName, this.productLink, this.isAd = false});

  final String food;
  final String amount;
  final int kcal;
  final String? productName;
  final String? productLink;
  final bool isAd;

  factory DietItem.fromJson(Map<String, dynamic> j) {
    final product = j['product'] as Map?;
    return DietItem(
      food: j['food_name'] as String,
      amount: j['amount'] as String,
      kcal: j['kcal'] as int,
      productName: product?['name'] as String?,
      productLink: product?['link_url'] as String?,
      isAd: product?['is_ad_labeled'] == true,
    );
  }
}

class DietMeal {
  const DietMeal({required this.type, required this.kcal, required this.items});

  final String type;
  final int kcal;
  final List<DietItem> items;

  factory DietMeal.fromJson(Map<String, dynamic> j) => DietMeal(
    type: j['meal_type'] as String,
    kcal: j['total_kcal'] as int,
    items: [for (final e in j['items'] as List) DietItem.fromJson(Map<String, dynamic>.from(e as Map))],
  );
}

class DietPlan {
  const DietPlan({required this.targetKcal, required this.carb, required this.protein, required this.fat, required this.meals});

  final int targetKcal;
  final int carb;
  final int protein;
  final int fat;
  final List<DietMeal> meals;

  factory DietPlan.fromJson(Map<String, dynamic> j) => DietPlan(
    targetKcal: j['target_kcal'] as int,
    carb: j['carb_g'] as int,
    protein: j['protein_g'] as int,
    fat: j['fat_g'] as int,
    meals: [for (final e in j['meals'] as List) DietMeal.fromJson(Map<String, dynamic>.from(e as Map))],
  );
}

class _DietDay {
  const _DietDay(this.plan);

  final DietPlan? plan;
}

class DietPage extends StatefulWidget {
  const DietPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<DietPage> createState() => _DietPageState();
}

class _DietPageState extends State<DietPage> {
  late final DateTime _today = DateUtils.dateOnly(DateTime.now());
  late DateTime _day = _today;
  int _revision = 0;
  bool _creating = false;

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<_DietDay> _load() async {
    try {
      final json = await widget.api.send('GET', '${ApiContract.dietPlans}?plan_date=${_iso(_day)}');
      return _DietDay(DietPlan.fromJson(json!));
    } on ApiRequestError catch (e) {
      if (e.failure.code == 'DIET_NOT_FOUND') return const _DietDay(null);
      rethrow;
    }
  }

  Future<int?> _latestDoneAnalysis() async {
    final json = await widget.api.send('GET', '${ApiContract.bodyAnalyses}?page=1&page_size=20');
    for (final e in json!['items'] as List) {
      final m = Map<String, dynamic>.from(e as Map);
      if (m['status'] == 'done') return m['analysis_id'] as int;
    }
    return null;
  }

  Future<void> _create() async {
    setState(() => _creating = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final analysisId = await _latestDoneAnalysis();
      if (analysisId == null) {
        messenger.showSnackBar(const SnackBar(content: Text('먼저 체형 분석을 완료해 주세요.')));
        return;
      }
      await widget.api.send('POST', ApiContract.dietPlans, body: {'analysis_id': analysisId});
      setState(() {
        _day = _today;
        _revision++;
      });
      messenger.showSnackBar(const SnackBar(content: Text('오늘부터 7일 식단을 만들었어요.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) => ManagementPage(
    title: '식단',
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 64,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            children: [
              for (var i = 0; i < 7; i++) _dayChip(_today.add(Duration(days: i))),
            ],
          ),
        ),
        Expanded(
          child: ApiLoadView<_DietDay>(
            key: ValueKey('$_day:$_revision'),
            load: _load,
            builder: (context, day, _) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: day.plan == null ? _empty() : _plan(day.plan!),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _dayChip(DateTime d) {
    const week = ['월', '화', '수', '목', '금', '토', '일'];
    final label = d == _today ? '오늘' : '${d.month}/${d.day} ${week[d.weekday - 1]}';
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: d == _day,
        selectedColor: AppColors.primarySoft,
        onSelected: (_) => setState(() => _day = d),
      ),
    );
  }

  List<Widget> _empty() => [
    const EmptyNote('이 날짜의 식단이 없어요.\n최근 체형 분석과 신체정보로 7일 식단을 만들 수 있어요.'),
    ReferenceButton(
      '식단 만들기',
      key: const Key('diet-create'),
      onPressed: _create,
      busy: _creating,
    ),
  ];

  List<Widget> _plan(DietPlan p) => [
    InfoCard(
      padding: const EdgeInsets.all(16),
      children: [
        Text('목표 ${p.targetKcal}kcal', style: ReferenceStyle.text(18, 26, weight: FontWeight.w500)),
        const SizedBox(height: 4),
        Text(
          '탄수화물 ${p.carb}g · 단백질 ${p.protein}g · 지방 ${p.fat}g',
          style: ReferenceStyle.text(13, 20, color: AppColors.muted),
        ),
      ],
    ),
    for (final meal in p.meals) ...[
      SectionLabel('${_mealLabels[meal.type] ?? meal.type} · ${meal.kcal}kcal'),
      InfoCard(
        children: [
          for (final item in meal.items)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.food, style: ReferenceStyle.text(15, 22)),
                        Text(item.amount, style: ReferenceStyle.text(13, 20, color: AppColors.muted)),
                        if (item.productName != null)
                          InkWell(
                            onTap: item.productLink == null
                                ? null
                                : () => launchUrl(Uri.parse(item.productLink!), mode: LaunchMode.externalApplication),
                            child: Text(
                              '${item.isAd ? '[광고·제휴] ' : ''}${item.productName}',
                              style: ReferenceStyle.text(12, 18, color: AppColors.primary),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text('${item.kcal}kcal', style: ReferenceStyle.text(13, 20, color: AppColors.muted)),
                ],
              ),
            ),
        ],
      ),
    ],
    const SizedBox(height: 20),
    ReferenceOutlineButton(
      _creating ? '만드는 중…' : '최근 분석으로 다시 만들기',
      onPressed: _creating ? null : _create,
    ),
    const SizedBox(height: 8),
    Text(
      '일반적인 영양 기준으로 만든 참고용 식단이에요. 알레르기·못 먹는 음식은 마이페이지에서 등록하면 빼고 만들어요.',
      style: ReferenceStyle.text(12, 18, color: AppColors.muted),
    ),
  ];
}
