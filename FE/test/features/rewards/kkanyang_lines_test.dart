import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fe/ui/core/widgets/kkanyang_lines.dart';
import 'package:fe/ui/core/widgets/mascot.dart';

void main() {
  setUp(KkanyangLines.reset);

  test('같은 상황의 대사는 다섯 개까지 순서대로 돌고 처음으로 돌아온다', () {
    final texts = [for (var i = 0; i < 6; i++) KkanyangLines.next('chatFirst').text];
    expect(texts.sublist(0, 5).toSet().length, 5);
    expect(texts[5], texts[0]);
  });

  test('직전과 같은 대사가 연속으로 나오지 않는다', () {
    for (final key in KkanyangLines.pools.keys) {
      if (KkanyangLines.pools[key]!.length < 2) continue;
      var prev = KkanyangLines.next(key).text;
      for (var i = 0; i < 8; i++) {
        final cur = KkanyangLines.next(key).text;
        expect(cur, isNot(prev), reason: key);
        prev = cur;
      }
    }
  });

  test('숫자 자리는 앱 값으로 채워진다', () {
    final line = KkanyangLines.next('shopPoor', values: {'left': 120});
    expect(line.text, isNot(contains('{left}')));
    expect(line.text, contains('120'));
  });

  test('모든 대사의 이미지 번호는 실제 에셋 파일과 대응한다', () {
    for (final pool in KkanyangLines.pools.values) {
      for (final line in pool) {
        expect(line.pose, inInclusiveRange(0, 40));
      }
    }
    for (final pool in KkanyangLines.pools.values) {
      for (final line in pool) {
        expect(File(kkanyangAsset(line.pose)).existsSync(), isTrue, reason: '${line.pose}');
      }
    }
    expect(kkanyangAsset(5), 'assets/mascot/kkanyang_05.png');
    expect(kkanyangAsset(0), kkanyangFaceAsset);
  });

  test('통증 단어가 있으면 감지한다', () {
    expect(mentionsPain('어깨가 너무 아파'), isTrue);
    expect(mentionsPain('오늘 어깨 운동 뭐 해?'), isFalse);
    expect(mentionsPain('아프리카 여행 가서 운동할래'), isFalse);
    expect(mentionsPain('무릎이 아픈데 어떡하지'), isTrue);
  });

  test('줄바꿈 방지는 단어 안쪽에만 결합 문자를 넣는다', () {
    final out = keepAll('준비돼 있어');
    expect(out.contains(' '), isTrue);
    expect(out.replaceAll('⁠', ''), '준비돼 있어');
  });
}
