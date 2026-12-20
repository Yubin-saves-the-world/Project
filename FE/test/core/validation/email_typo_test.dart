import 'package:fe/core/validation/email_typo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('자주 나는 도메인 오타는 고친 주소를 제안한다', () {
    expect(EmailTypo.suggest('jihan@gmail.cpm'), 'jihan@gmail.com');
    expect(EmailTypo.suggest('jihan@gmail.con'), 'jihan@gmail.com');
    expect(EmailTypo.suggest('jihan@gmial.com'), 'jihan@gmail.com');
    expect(EmailTypo.suggest('jihan@gmai.com'), 'jihan@gmail.com');
    expect(EmailTypo.suggest('Jihan@Naver.con '), 'jihan@naver.com');
    expect(EmailTypo.suggest('jihan@naevr.com'), 'jihan@naver.com');
    expect(EmailTypo.suggest('jihan@hanmail.ner'), 'jihan@hanmail.net');
    expect(EmailTypo.suggest('jihan@daum.nte'), 'jihan@daum.net');
  });

  test('맞는 주소나 실제로 있는 비슷한 도메인은 건드리지 않는다', () {
    expect(EmailTypo.suggest('jihan@gmail.com'), isNull);
    expect(EmailTypo.suggest('jihan@naver.com'), isNull);
    expect(EmailTypo.suggest('jihan@mail.com'), isNull);
    expect(EmailTypo.suggest('jihan@me.com'), isNull);
    expect(EmailTypo.suggest('jihan@gmx.com'), isNull);
    expect(EmailTypo.suggest('jihan@school.ac.kr'), isNull);
    expect(EmailTypo.suggest('jihan@company.co.kr'), isNull);
  });

  test('형식이 덜 된 입력에는 제안하지 않는다', () {
    expect(EmailTypo.suggest(''), isNull);
    expect(EmailTypo.suggest('jihan'), isNull);
    expect(EmailTypo.suggest('jihan@'), isNull);
    expect(EmailTypo.suggest('@gmail.cpm'), isNull);
    expect(EmailTypo.suggest('jihan@gm'), isNull);
  });
}
