class InbodyDraft {
  const InbodyDraft({
    this.weightKg,
    this.skeletalMuscleKg,
    this.bodyFatKg,
    this.bodyFatPercent,
    this.bmrKcal,
    this.visceralFatLevel,
    this.inbodyScore,
  });

  final double? weightKg;
  final double? skeletalMuscleKg;
  final double? bodyFatKg;
  final double? bodyFatPercent;
  final int? bmrKcal;
  final int? visceralFatLevel;
  final int? inbodyScore;

  int get filledCount => [
    weightKg,
    skeletalMuscleKg,
    bodyFatKg,
    bodyFatPercent,
    bmrKcal,
    visceralFatLevel,
    inbodyScore,
  ].whereType<num>().length;
}

class _Field {
  const _Field(
    this.labels,
    this.min,
    this.max, {
    this.skipBefore = const [],
    this.skipAfter = const [],
  });
  final List<String> labels;
  final double min, max;
  final List<String> skipBefore, skipAfter;
}

const _weight = _Field(
  ['체중', 'weight'],
  20,
  300,
  skipBefore: ['적정', '목표', '표준'],
  skipAfter: ['조절', 'control'],
);
const _muscle = _Field(['골격근량', 'skeletal muscle mass', 'smm'], 5, 100);
const _fatKg = _Field(
  ['체지방량', 'body fat mass'],
  1,
  200,
  skipAfter: ['조절', 'control'],
);
const _fatPercent = _Field(['체지방률', 'percent body fat', 'pbf'], 2, 70);
const _bmr = _Field(['기초대사량', 'basal metabolic rate', 'bmr'], 500, 4000);
const _visceral = _Field(['내장지방레벨', 'visceral fat level'], 1, 30);
const _score = _Field(['인바디점수', 'inbody score'], 0, 100);

final _number = RegExp(r'\d+(?:\.\d+)?');

String _clean(String line) => line
    .replaceAllMapped(RegExp(r'(\d),(\d{3})(?!\d)'), (m) => '${m[1]}${m[2]}')
    .replaceAll(RegExp(r'(?<=\d),(?=\d)'), '.')
    .replaceAll(RegExp(r'[(\[][^)\]]*[)\]]'), ' ')
    .replaceAll(RegExp(r'\d+(?:\.\d+)?\s*[~∼-]\s*\d+(?:\.\d+)?'), ' ');

RegExp _labelPattern(String label) => RegExp(
  label
      .split('')
      .where((c) => c.trim().isNotEmpty)
      .map(RegExp.escape)
      .join(r'\s*'),
  caseSensitive: false,
);

bool _skipped(String line, Match m, _Field field) {
  final before = line.substring(0, m.start).replaceAll(' ', '').toLowerCase();
  final after = line.substring(m.end).replaceAll(' ', '').toLowerCase();
  return field.skipBefore.any(before.endsWith) ||
      field.skipAfter.any(after.startsWith);
}

bool _hasAnyLabel(String line) => [
  _weight,
  _muscle,
  _fatKg,
  _fatPercent,
  _bmr,
  _visceral,
  _score,
].any((f) => f.labels.any((l) => _labelPattern(l).hasMatch(line)));

double? _find(List<String> lines, _Field field) {
  for (var i = 0; i < lines.length; i++) {
    final line = _clean(lines[i]);
    for (final label in field.labels) {
      for (final m in _labelPattern(label).allMatches(line)) {
        if (_skipped(line, m, field)) continue;
        final rest = line.substring(m.end);
        final candidates = [
          rest,
          for (var j = i + 1; j < lines.length && j <= i + 2; j++)
            if (!_hasAnyLabel(lines[j])) _clean(lines[j]),
        ];
        for (final text in candidates) {
          final n = _number.firstMatch(text);
          if (n == null) continue;
          final value = double.parse(n[0]!);
          if (value >= field.min && value <= field.max) return value;
          break;
        }
      }
    }
  }
  return null;
}

InbodyDraft parseInbodyText(List<String> lines) {
  int? whole(double? v) => v?.round();
  return InbodyDraft(
    weightKg: _find(lines, _weight),
    skeletalMuscleKg: _find(lines, _muscle),
    bodyFatKg: _find(lines, _fatKg),
    bodyFatPercent: _find(lines, _fatPercent),
    bmrKcal: whole(_find(lines, _bmr)),
    visceralFatLevel: whole(_find(lines, _visceral)),
    inbodyScore: whole(_find(lines, _score)),
  );
}
