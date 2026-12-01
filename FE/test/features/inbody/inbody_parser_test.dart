import 'package:fe/features/inbody/data/inbody_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('한국어 결과지 행에서 측정값만 읽고 정상 범위 숫자는 건너뛴다', () {
    final d = parseInbodyText([
      'InBody 체성분 분석',
      '체중 Weight 72.3 kg (55.0~74.4)',
      '골격근량 Skeletal Muscle Mass 33.1 (27.6~33.7)',
      '체지방량 Body Fat Mass 14.2 (8.8~17.6)',
      '체지방률 Percent Body Fat 19.6 % (10.0~20.0)',
      '적정체중 68.0 kg',
      '체중조절 -4.3 kg',
      '기초대사량 1,650 kcal',
      '내장지방레벨 6',
      '인바디점수 78/100점',
    ]);
    expect(d.weightKg, 72.3);
    expect(d.skeletalMuscleKg, 33.1);
    expect(d.bodyFatKg, 14.2);
    expect(d.bodyFatPercent, 19.6);
    expect(d.bmrKcal, 1650);
    expect(d.visceralFatLevel, 6);
    expect(d.inbodyScore, 78);
    expect(d.filledCount, 7);
  });

  test('값이 다음 줄에 있거나 글자 사이에 공백이 끼어도 읽는다', () {
    final d = parseInbodyText([
      '골 격 근 량',
      '31.8',
      'Percent Body Fat',
      '22,4',
      'InBody Score',
      '71 점',
    ]);
    expect(d.skeletalMuscleKg, 31.8);
    expect(d.bodyFatPercent, 22.4);
    expect(d.inbodyScore, 71);
    expect(d.weightKg, isNull);
  });

  test('범위를 벗어난 값과 적정체중만 있는 경우는 비워 둔다', () {
    final d = parseInbodyText([
      '목표체중 65.0',
      '체지방률 520',
      '기초대사량 12',
    ]);
    expect(d.weightKg, isNull);
    expect(d.bodyFatPercent, isNull);
    expect(d.bmrKcal, isNull);
    expect(d.filledCount, 0);
  });
}
