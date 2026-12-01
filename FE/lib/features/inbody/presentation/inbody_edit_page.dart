import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_contract.dart';
import '../../../ui/core/theme/app_colors.dart';
import '../../../ui/core/widgets/api_load_view.dart';
import '../../../ui/core/widgets/design_reference_page.dart';
import '../../../ui/core/widgets/management_page.dart';
import '../data/inbody_models.dart';
import '../data/inbody_parser.dart';
import '../data/text_recognizer.dart';

typedef InbodyImagePicker = Future<String?> Function(ImageSource source);

Future<String?> pickInbodyImage(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 2400,
    maxHeight: 2400,
    imageQuality: 90,
    requestFullMetadata: false,
  );
  return file?.path;
}

class _Spec {
  const _Spec(
    this.key,
    this.label,
    this.unit,
    this.min,
    this.max, {
    this.integer = false,
    this.required = false,
  });
  final String key, label, unit;
  final double min, max;
  final bool integer, required;
}

const _specs = [
  _Spec('weight_kg', '체중', 'kg', 20, 300, required: true),
  _Spec('skeletal_muscle_kg', '골격근량', 'kg', 5, 100),
  _Spec('body_fat_kg', '체지방량', 'kg', 1, 200),
  _Spec('body_fat_percent', '체지방률', '%', 2, 70),
  _Spec('bmr_kcal', '기초대사량', 'kcal', 500, 4000, integer: true),
  _Spec('visceral_fat_level', '내장지방 레벨', '', 1, 30, integer: true),
  _Spec('inbody_score', '인바디 점수', '점', 0, 100, integer: true),
];

class InbodyEditPage extends StatefulWidget {
  const InbodyEditPage({
    super.key,
    required this.api,
    this.recognizer = const DeviceTextRecognizer(),
    this.pickImage = pickInbodyImage,
  });

  final ApiClient api;
  final TextRecognizer recognizer;
  final InbodyImagePicker pickImage;

  @override
  State<InbodyEditPage> createState() => _InbodyEditPageState();
}

class _InbodyEditPageState extends State<InbodyEditPage> {
  final _controllers = {for (final s in _specs) s.key: TextEditingController()};
  final _errors = <String, String>{};
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  String? _photoPath;
  String? _scanMessage;
  bool _scanFailed = false;
  bool _scanning = false;
  bool _fromPhoto = false;
  bool _saving = false;
  String? _saveError;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    String? path;
    try {
      path = await widget.pickImage(source);
    } on PlatformException {
      setState(() {
        _scanFailed = true;
        _scanMessage = '카메라 또는 사진 접근이 허용되지 않았어요. 기기 설정에서 권한을 확인해 주세요.';
      });
      return;
    }
    if (path == null || !mounted) return;
    setState(() {
      _photoPath = path;
      _scanMessage = null;
      _scanFailed = false;
    });
    if (!widget.recognizer.available) {
      setState(
        () => _scanMessage =
            '이 기기에서는 자동 읽기를 아직 지원하지 않아요. 사진은 함께 저장되니 수치를 직접 입력해 주세요.',
      );
      return;
    }
    setState(() => _scanning = true);
    try {
      final draft = parseInbodyText(await widget.recognizer.recognize(path));
      if (!mounted) return;
      void put(String key, num? v) {
        if (v != null) _controllers[key]!.text = inbodyNumber(v);
      }

      put('weight_kg', draft.weightKg);
      put('skeletal_muscle_kg', draft.skeletalMuscleKg);
      put('body_fat_kg', draft.bodyFatKg);
      put('body_fat_percent', draft.bodyFatPercent);
      put('bmr_kcal', draft.bmrKcal);
      put('visceral_fat_level', draft.visceralFatLevel);
      put('inbody_score', draft.inbodyScore);
      setState(() {
        _fromPhoto = draft.filledCount > 0;
        _errors.clear();
        _scanFailed = draft.filledCount == 0;
        _scanMessage = draft.filledCount == 0
            ? '결과지에서 수치를 찾지 못했어요. 밝은 곳에서 결과지 전체가 보이게 다시 찍거나 직접 입력해 주세요.'
            : '${draft.filledCount}개 항목을 읽었어요. 결과지와 같은지 꼭 확인해 주세요.';
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _scanFailed = true;
          _scanMessage = apiErrorMessage(e);
        });
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Map<String, Object>? _validate() {
    _errors.clear();
    final body = <String, Object>{
      'measured_on': _iso(_date),
      'source': _fromPhoto ? 'photo' : 'manual',
    };
    for (final s in _specs) {
      final text = _controllers[s.key]!.text.trim().replaceAll(',', '.');
      if (text.isEmpty) {
        if (s.required) _errors[s.key] = '${s.label}을(를) 입력해 주세요.';
        continue;
      }
      final v = double.tryParse(text);
      if (v == null ||
          v < s.min ||
          v > s.max ||
          (s.integer && v != v.roundToDouble())) {
        _errors[s.key] =
            '${s.label}은(는) ${inbodyNumber(s.min)}~${inbodyNumber(s.max)}${s.unit} 사이 ${s.integer ? '정수' : '숫자'}로 입력해 주세요.';
        continue;
      }
      body[s.key] = s.integer ? v.round() : v;
    }
    final w = body['weight_kg'] as num?, f = body['body_fat_kg'] as num?;
    if (w != null && f != null && f >= w) {
      _errors['body_fat_kg'] = '체지방량은 체중보다 작아야 해요.';
    }
    return _errors.isEmpty ? body : null;
  }

  Future<void> _save() async {
    final body = _validate();
    setState(() => _saveError = null);
    if (body == null) return;
    setState(() => _saving = true);
    try {
      final saved = InbodyRecord.fromJson(
        (await widget.api.send('POST', ApiContract.inbody, body: body))!,
      );
      final photo = _photoPath;
      if (photo != null) {
        try {
          await widget.api.upload(
            ApiContract.inbodyPhoto(saved.id),
            method: 'PUT',
            files: [await http.MultipartFile.fromPath('image', photo)],
          );
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '수치는 저장했지만 결과지 사진을 올리지 못했어요. ${apiErrorMessage(e)}',
                ),
              ),
            );
          }
        }
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiRequestError catch (e) {
      setState(() {
        for (final f in e.failure.fields ?? const []) {
          _errors[f.field] = f.reason;
        }
        _saveError = (e.failure.fields?.isNotEmpty ?? false)
            ? null
            : e.failure.displayMessage;
      });
    } catch (e) {
      setState(() => _saveError = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateUtils.dateOnly(now),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) => ManagementPage(
    title: '인바디 기록',
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Text(
          '결과지를 찍으면 수치를 자동으로 읽어요. 읽은 값은 저장하기 전에 결과지와 비교해 확인해 주세요.',
          style: ReferenceStyle.text(13, 20, color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        ReferenceButton(
          '결과지 촬영',
          key: const Key('inbody-camera'),
          icon: Icons.photo_camera_outlined,
          onPressed: _scanning || _saving
              ? null
              : () => _pick(ImageSource.camera),
        ),
        const SizedBox(height: 8),
        ReferenceOutlineButton(
          '앨범에서 선택',
          key: const Key('inbody-gallery'),
          icon: Icons.photo_library_outlined,
          onPressed: _scanning || _saving
              ? null
              : () => _pick(ImageSource.gallery),
        ),
        if (_photoPath != null) ...[
          const SizedBox(height: 12),
          InfoCard(
            padding: const EdgeInsets.all(12),
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(_photoPath!),
                      width: 64,
                      height: 84,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _scanning
                        ? Row(
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '결과지를 읽는 중이에요',
                                style: ReferenceStyle.text(14, 21),
                              ),
                            ],
                          )
                        : Text(
                            _scanMessage ?? '결과지 사진을 함께 저장해요.',
                            key: const Key('inbody-scan-message'),
                            style: ReferenceStyle.text(
                              13,
                              20,
                              color: _scanFailed
                                  ? AppColors.error
                                  : AppColors.text,
                            ),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ] else if (_scanMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            _scanMessage!,
            style: ReferenceStyle.text(13, 20, color: AppColors.error),
          ),
        ],
        const SectionLabel('측정 수치'),
        InfoCard(
          children: [
            ListTile(
              title: Text('측정일', style: ReferenceStyle.text(15, 22)),
              trailing: Text(
                '${_date.year}.${_date.month}.${_date.day}',
                style: ReferenceStyle.text(14, 21, color: AppColors.primary),
              ),
              onTap: _pickDate,
            ),
            for (final s in _specs)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: TextField(
                  key: Key('inbody-${s.key}'),
                  controller: _controllers[s.key],
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: !s.integer,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  onChanged: (_) {
                    if (_errors.remove(s.key) != null) setState(() {});
                  },
                  decoration: InputDecoration(
                    labelText: s.required ? '${s.label} (필수)' : s.label,
                    suffixText: s.unit.isEmpty ? null : s.unit,
                    errorText: _errors[s.key],
                    errorMaxLines: 2,
                  ),
                ),
              ),
          ],
        ),
        if (_saveError != null) ...[
          const SizedBox(height: 12),
          Text(
            _saveError!,
            style: ReferenceStyle.text(13, 20, color: AppColors.error),
          ),
        ],
        const SizedBox(height: 20),
        ReferenceButton(
          '저장',
          key: const Key('inbody-save'),
          onPressed: _saving || _scanning ? null : _save,
          busy: _saving,
        ),
      ],
    ),
  );
}
