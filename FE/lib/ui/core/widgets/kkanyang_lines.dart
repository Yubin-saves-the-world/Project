enum BubbleKind { say, shout, think, whisper, calm }

class KkanyangLine {
  const KkanyangLine(this.pose, this.text, [this.kind = BubbleKind.say]);

  final int pose;
  final String text;
  final BubbleKind kind;

  KkanyangLine filled(Map<String, Object> values) {
    var out = text;
    values.forEach((key, value) => out = out.replaceAll('{$key}', '$value'));
    return KkanyangLine(pose, out, kind);
  }
}

abstract final class KkanyangLines {
  static final Map<String, int> _counters = {};

  static const Map<String, List<KkanyangLine>> pools = {
    'shopRich': [
      KkanyangLine(1, '무빗 {balance}이나 있네. 모아만 두지 말고 하나 골라.'),
      KkanyangLine(2, '쌓아 두기만 하면 의미 없어. 쓸 거면 써.'),
      KkanyangLine(19, '골라 봐. …기다리는 거 별로 안 좋아하거든.'),
    ],
    'shopPoor': [
      KkanyangLine(27, '쿠폰까지 {left} 남았어. 한숨 쉴 시간에 한 세트 해.'),
      KkanyangLine(35, '아직 모자라. 오늘 루틴만 끝내도 절반은 채워.'),
      KkanyangLine(16, '{left}만 더 모으면 돼. 고민하지 말고 운동해.', BubbleKind.think),
    ],
    'shopConfirm': [
      KkanyangLine(16, '진짜 바꿀 거야? 한 번 바꾸면 못 물러.', BubbleKind.think),
    ],
    'shopSuccess': [
      KkanyangLine(19, '자, 받아. 잃어버려도 난 몰라.'),
      KkanyangLine(20, '쿠폰함에 넣어 놨어. 까먹지 말고 써.'),
    ],
    'freezeBuy': [
      KkanyangLine(19, '자, 보호권. 하루는 봐줄게. 두 번은 안 봐줘.'),
      KkanyangLine(2, '넣어 놨어. 쓸 일 없게 하는 게 제일 좋지만.'),
    ],
    'freezeUse': [
      KkanyangLine(17, '어제는 봐줬어. 오늘부터는 네 몫이야.'),
    ],
    'shopEmpty': [
      KkanyangLine(13, '오늘 진열은 끝이야. 나도 쉬어야지. 내일 와.', BubbleKind.whisper),
    ],
    'couponsEmpty': [
      KkanyangLine(31, '쿠폰함이 텅 비었네. 무빗부터 모아.', BubbleKind.whisper),
    ],
    'couponsHas': [
      KkanyangLine(20, '쿠폰함에 넣어 놨어. 까먹지 말고 써.'),
    ],
    'couponsUsed': [
      KkanyangLine(24, '…잘 썼어? 다음엔 말 안 해도 알아서 와.'),
    ],
    'couponsSoon': [
      KkanyangLine(34, '이 쿠폰 곧 만료돼! 쓸 거면 서둘러.', BubbleKind.shout),
    ],
    'couponsExpired': [
      KkanyangLine(35, '기간 지났네. …미리 말해 줄걸. 아니, 내 탓 아니야.'),
    ],
    'doneQuiet': [
      KkanyangLine(1, '…했네. 칭찬 아니야. 내일도 이만큼 해야 인정할 거야.'),
      KkanyangLine(9, '고생했어. …방금 말은 못 들은 걸로 해.'),
      KkanyangLine(39, '마지막 세트 버티는 거 봤어. …못 본 척했지만.'),
      KkanyangLine(12, '물 마셔. 쓰러지면 내가 귀찮아져.'),
      KkanyangLine(2, '오늘 몫은 끝. 다음엔 알아서 와.'),
    ],
    'doneRoutine': [
      KkanyangLine(19, '자, 받아. 네가 번 거야. 내가 주는 거 아니고.'),
      KkanyangLine(1, '오늘은 합격. 만점은 아니고, 합격.'),
      KkanyangLine(9, '루틴 끝. …방금 말은 못 들은 걸로 해.'),
      KkanyangLine(24, '오늘 루틴 끝. 푹 쉬어. …칭찬 아니야.'),
      KkanyangLine(39, '…짝짝. 이건 딱 한 번만 해 줄 거야.'),
    ],
    'doneRecord': [
      KkanyangLine(11, '신기록이네…! 아, 놀란 거 아니야. 숫자가 좀 컸을 뿐이야.'),
      KkanyangLine(21, '기록 갱신이네. 이제 다음 목표 정해야지.'),
      KkanyangLine(24, '이 정도는 해야 내 앞에서 큰소리치지.'),
      KkanyangLine(40, '신기록. …경례는 이번만이야.'),
      KkanyangLine(19, '기록이 올랐네. 무빗도 받아 가.'),
    ],
    'homePre': [
      KkanyangLine(5, '오늘 루틴 준비해 놨어. 너만 오면 돼. …기다린 건 아니고.'),
      KkanyangLine(16, "'이따가 할게', 어제도 들은 말인데.", BubbleKind.think),
      KkanyangLine(14, '핑계 댈 시간에 첫 세트 끝나겠다.', BubbleKind.shout),
      KkanyangLine(34, '지금 시작하면 딱 맞아. 시계 봐.'),
      KkanyangLine(7, '딱 5분만 해. 내가 재 줄게.'),
    ],
    'homeDone': [
      KkanyangLine(1, '…했네. 칭찬 아니야. 내일도 이만큼 해야 인정할 거야.'),
      KkanyangLine(9, '오늘은 합격. 만점은 아니고, 합격.'),
      KkanyangLine(39, '마지막 세트 버티는 거 봤어. …못 본 척했지만.'),
      KkanyangLine(11, '벌써 끝났어? …나쁘지 않네.'),
      KkanyangLine(12, '물 마셔. 쓰러지면 내가 귀찮아져.'),
    ],
    'homeRest': [
      KkanyangLine(13, '오늘은 쉬는 날이야. 깨우지 마.', BubbleKind.whisper),
      KkanyangLine(24, '쉬는 것도 계획이야. 게으른 거 아니고.'),
      KkanyangLine(27, '쉬면서 죄책감 갖지 마. 그럼 쉬는 게 아니잖아.'),
      KkanyangLine(15, '나도 쉴 거야. 오늘은 아무것도 안 해.', BubbleKind.whisper),
      KkanyangLine(2, '가볍게 스트레칭 정도는 괜찮아. …선택은 네 몫이고.'),
    ],
    'homeBack': [
      KkanyangLine(30, '어, 왔네? 이게 며칠 만이야!', BubbleKind.shout),
      KkanyangLine(15, '오랜만이네. 소파는 안 변했더라. 너는 좀 변했길 바랄게.'),
      KkanyangLine(35, '늦은 거 아니야. 지금 시작하는 게 제일 빨라. …한 번만 말할 거야.'),
      KkanyangLine(33, '무리하지 마. 5분만 해. 그다음은 그때 보자.'),
      KkanyangLine(40, '돌아왔으니 칭찬은 해 줄게. 오늘은 가볍게 하자.'),
    ],
    'homeNoPlan': [
      KkanyangLine(36, '일정부터 정해. 계획 없이 하면 그냥 산책이야.'),
      KkanyangLine(17, '요일부터 정해. 안 정하면 내가 정해 버린다.'),
    ],
    'authFirst': [
      KkanyangLine(3, '난 까냥, 네 코치야. …잘 부탁한다는 말은 안 할 거야.'),
      KkanyangLine(4, '또 왔어? …반갑다는 건 아니고.', BubbleKind.think),
      KkanyangLine(28, '로그인부터 해. 나 졸려.', BubbleKind.whisper),
      KkanyangLine(2, '왔네. 오늘은 뭘 미룰 거야?'),
      KkanyangLine(17, '이메일이랑 비밀번호 쳐. 빨리 끝나면 나도 쉴 수 있어.'),
    ],
    'profileForm': [
      KkanyangLine(36, '거짓말하면 티 나. 있는 그대로 적어.'),
      KkanyangLine(35, '키랑 몸무게는 비밀로 해 줄게. 나 입 무거워.'),
      KkanyangLine(32, '금방 끝나. 1분이면 돼. 내가 재 줄게.'),
      KkanyangLine(17, '빈칸 있으면 다음으로 못 가. 나도 어쩔 수 없어.'),
      KkanyangLine(40, '다 적었네. …빠른데? 처음치고는.'),
    ],
    'analysisRun': [
      KkanyangLine(6, '밝은 곳에서 전신이 나오게 찍어. 흐리면 나도 못 재.'),
      KkanyangLine(26, '재는 중이야. 재촉하지 마.'),
      KkanyangLine(4, '기다리는 것도 훈련이야.', BubbleKind.think),
      KkanyangLine(33, '발끝까지 다 나오게 찍어. 잘리면 제대로 못 재.'),
      KkanyangLine(37, '손 떨면 흐려져. 가만히 있어.'),
    ],
    'analysisResult': [
      KkanyangLine(27, '사진으로 잰 참고용 수치야. 진단은 아니고.'),
      KkanyangLine(36, '숫자는 숫자일 뿐이야. 판단은 네가 해.'),
    ],
    'analysisFail': [
      KkanyangLine(18, '사진이 이상해서 못 재겠어. 밝은 데서 다시 찍어. …내 잘못 아니야.'),
      KkanyangLine(14, '사람이 안 보여. 카메라 앞에 서 봐.'),
    ],
    'analysisLimit': [
      KkanyangLine(37, '오늘은 여기까지야. 하루 세 번이라고 했잖아. 내일 와.'),
    ],
    'workoutMid': [
      KkanyangLine(21, '한 세트 끝. 다음 세트 가자.'),
      KkanyangLine(8, '쉬는 시간이야. 딱 그만큼만 쉬어.'),
      KkanyangLine(12, '물 마셔. 쓰러지면 내가 귀찮아져.'),
      KkanyangLine(23, '자세 무너지면 바로 멈춰. 다치면 네 손해야.', BubbleKind.shout),
      KkanyangLine(38, '…힘들면 쉬어. 무리하는 건 의욕이 아니야.', BubbleKind.calm),
    ],
    'streakGo': [
      KkanyangLine(2, '{n}일째네. 의외인데. …계속 의외여도 돼.'),
      KkanyangLine(11, '7일. 이 정도면 습관이라고 불러 줄 수 있어.'),
      KkanyangLine(34, '{n}일 연속인데 오늘 쉬면 아깝잖아. 5분이면 돼.'),
      KkanyangLine(18, '끊겼네. …됐어, 다시 세면 돼. 오늘 1일부터.'),
      KkanyangLine(24, '30일. 으흠. 이 정도는 해야 내 앞에서 큰소리치지.'),
    ],
    'streakRun': [
      KkanyangLine(2, '{n}일째네. 의외인데. …계속 의외여도 돼.'),
    ],
    'streakKeep': [
      KkanyangLine(34, '{n}일 연속인데 오늘 쉬면 아깝잖아. 5분이면 돼.'),
    ],
    'streak7': [
      KkanyangLine(11, '{n}일 연속이야. 이 정도면 습관이라고 불러 줄게.'),
    ],
    'streak30': [
      KkanyangLine(24, '{n}일 연속. 으흠, 이 정도는 해야 내 앞에서 큰소리치지.'),
    ],
    'errNet': [
      KkanyangLine(29, '연결이 안 돼. 내 잘못 아니야. …다시 해 볼게.'),
    ],
    'errServer': [
      KkanyangLine(30, '어, 나 아무것도 안 건드렸어. 조금 있다가 다시 해 봐.'),
    ],
    'loading': [
      KkanyangLine(26, '잠깐, 정리 중이야. …기다리는 것도 훈련이거든.'),
    ],
    'emptyRecord': [
      KkanyangLine(31, '아직 아무것도 없네. 첫 운동부터 해 와.', BubbleKind.whisper),
    ],
    'emptyCommunity': [
      KkanyangLine(28, '아무도 글을 안 썼네. 네가 먼저 써 봐. 난 안 쓸 거지만.', BubbleKind.whisper),
    ],
    'chatFirst': [
      KkanyangLine(0, '하… 또 왔네. 난 까냥, 네 코치야. 궁금한 거 있으면 말해.'),
      KkanyangLine(2, '뭔데. 말해 봐.'),
      KkanyangLine(36, '궁금한 거 적어 봐.'),
      KkanyangLine(4, '말해 봐. 바쁘거든. …사실 안 바빠.', BubbleKind.think),
      KkanyangLine(28, '또 왔네. …뭐, 나쁘진 않아.', BubbleKind.whisper),
    ],
    'chatWaiting': [
      KkanyangLine(0, '잠깐, 생각 중이야. 재촉하지 마.'),
      KkanyangLine(0, '기다려 봐. 대충 답하긴 싫으니까.'),
      KkanyangLine(0, '음… 어디 보자.'),
      KkanyangLine(0, '정리하는 중이야. 조용히 해 봐.'),
      KkanyangLine(0, '곧 말해 줄게. …기다리는 것도 훈련이야.'),
    ],
    'chatHint': [
      KkanyangLine(0, '뭔데. 물어봐.'),
      KkanyangLine(0, '궁금한 거 적어 봐.'),
      KkanyangLine(0, '말해 봐.'),
    ],
  };

  static KkanyangLine next(String key, {Map<String, Object> values = const {}}) {
    final pool = pools[key]!;
    final index = _counters.update(key, (v) => v + 1, ifAbsent: () => 0);
    return pool[index % pool.length].filled(values);
  }

  static void reset() => _counters.clear();
}

final RegExp _painWords = RegExp(r'아파|아팠|아픔|아플|아프[다고네면니지]|아픈|통증|어지러|쑤시|쑤셔|쑤셨|욱신|찌릿|저려|저렸|저림|다쳤|부상|결려|결렸|삐끗|삐었|접질|시큰|따끔|(무릎|허리|어깨|손목|발목|팔꿈치|목|등)[^.]{0,4}불편');

bool mentionsPain(String text) => _painWords.hasMatch(text);
