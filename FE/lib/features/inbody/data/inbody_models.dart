class InbodyRecord {
  const InbodyRecord({
    required this.id,
    required this.measuredOn,
    required this.weightKg,
    this.skeletalMuscleKg,
    this.bodyFatKg,
    this.bodyFatPercent,
    this.leanMassKg,
    this.bmrKcal,
    this.visceralFatLevel,
    this.inbodyScore,
    this.fromPhoto = false,
    this.hasPhoto = false,
  });

  final int id;
  final DateTime measuredOn;
  final double weightKg;
  final double? skeletalMuscleKg, bodyFatKg, bodyFatPercent, leanMassKg;
  final int? bmrKcal, visceralFatLevel, inbodyScore;
  final bool fromPhoto, hasPhoto;

  static double? _d(Object? v) => (v as num?)?.toDouble();

  factory InbodyRecord.fromJson(Map<String, dynamic> j) => InbodyRecord(
    id: j['inbody_id'] as int,
    measuredOn: DateTime.parse(j['measured_on'] as String),
    weightKg: _d(j['weight_kg'])!,
    skeletalMuscleKg: _d(j['skeletal_muscle_kg']),
    bodyFatKg: _d(j['body_fat_kg']),
    bodyFatPercent: _d(j['body_fat_percent']),
    leanMassKg: _d(j['lean_mass_kg']),
    bmrKcal: j['bmr_kcal'] as int?,
    visceralFatLevel: j['visceral_fat_level'] as int?,
    inbodyScore: j['inbody_score'] as int?,
    fromPhoto: j['source'] == 'photo',
    hasPhoto: j['has_photo'] == true,
  );

  String get dateLabel =>
      '${measuredOn.year}.${measuredOn.month}.${measuredOn.day}';
}

String inbodyNumber(num v) =>
    v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1);
