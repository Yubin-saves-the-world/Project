import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_contract.dart';
import '../../../../ui/core/theme/app_colors.dart';
import '../../../../ui/core/widgets/api_load_view.dart';
import '../../../../ui/core/widgets/app_icon.dart';
import '../../../../ui/core/widgets/design_reference_page.dart';
import '../../../../ui/core/widgets/management_page.dart';

class Allergy {
  const Allergy({required this.id, required this.item});

  final int id;
  final String item;

  factory Allergy.fromJson(Map<String, dynamic> j) =>
      Allergy(id: j['allergy_id'] as int, item: j['item'] as String);
}

class AllergyPage extends StatefulWidget {
  const AllergyPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<AllergyPage> createState() => _AllergyPageState();
}

class _AllergyPageState extends State<AllergyPage> {
  final _controller = TextEditingController();
  String? _inputError;
  bool _busy = false;
  int _revision = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<List<Allergy>> _load() async {
    final json = await widget.api.send('GET', ApiContract.allergies);
    return [
      for (final e in json!['items'] as List)
        Allergy.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
  }

  Future<void> _add() async {
    final item = _controller.text.trim();
    if (item.isEmpty) {
      setState(() => _inputError = '음식 이름을 입력해 주세요.');
      return;
    }
    if (item.length > 30) {
      setState(() => _inputError = '30자 이내로 입력해 주세요.');
      return;
    }
    setState(() {
      _busy = true;
      _inputError = null;
    });
    try {
      await widget.api.send('POST', ApiContract.allergies, body: {'item': item});
      _controller.clear();
      setState(() => _revision++);
    } catch (e) {
      setState(() => _inputError = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(Allergy allergy) async {
    try {
      await widget.api.send('DELETE', ApiContract.allergy(allergy.id));
      setState(() => _revision++);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) => ManagementPage(
    title: '알레르기·못 먹는 음식',
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '식단을 만들 때 여기 적은 음식은 빼고 추천해요.',
                style: ReferenceStyle.text(13, 20, color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('allergy-input'),
                      controller: _controller,
                      enabled: !_busy,
                      maxLength: 30,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _add(),
                      decoration: InputDecoration(
                        hintText: '예: 땅콩, 우유',
                        counterText: '',
                        errorText: _inputError,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: FilledButton(
                      key: const Key('allergy-add'),
                      onPressed: _busy ? null : _add,
                      child: const Text('추가'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ApiLoadView<List<Allergy>>(
            key: ValueKey(_revision),
            load: _load,
            builder: (context, items, _) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                if (items.isEmpty)
                  const EmptyNote('등록한 음식이 없어요.')
                else
                  InfoCard(
                    children: [
                      for (final a in items)
                        ListTile(
                          title: Text(a.item, style: ReferenceStyle.text(15, 22)),
                          trailing: IconButton(
                            tooltip: '${a.item} 삭제',
                            onPressed: () => _remove(a),
                            icon: const AppIcon(Icons.close_rounded, size: 20, color: AppColors.muted),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
