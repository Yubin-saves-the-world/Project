package com.asdf.board.be.coach;

import java.util.List;
import java.util.Optional;
import java.util.regex.Pattern;

public final class CoachPrompt {

    private static final Pattern PAIN = Pattern.compile(
            "아파|아팠|아픔|아플|아프[다고네면니지]|아픈|통증|어지러|쑤시|쑤셔|쑤셨|욱신|찌릿|저려|저렸|저림|다쳤|부상|결려|결렸|삐끗|삐었|접질|시큰|따끔|(무릎|허리|어깨|손목|발목|팔꿈치|목|등)[^.]{0,4}불편");
    private static final Pattern CRISIS = Pattern.compile(
            "죽고 ?싶|자해|자살|살기 ?싫|사라지고 ?싶");

    private static final Pattern DIZZY = Pattern.compile("어지러");
    private static final Pattern BREATH = Pattern.compile(
            "숨(이|을)? ?(안|못) ?쉬|숨쉬기 ?(힘|어려)|가슴이? ?(답답|조여|조이)");
    private static final Pattern BODY_IMAGE = Pattern.compile(
            "뚱뚱|살쪘|살 ?쪄|못생|몸매|비만|돼지");

    private static final List<String> PAIN_REPLIES = List.of(
            "잠깐, 그건 멈춰. 아픈 걸 참는 건 의욕이 아니야. 오늘은 쉬어. 계속 아프면 병원에 가 봐. 나는 의사가 아니라서 진단은 못 해.",
            "무리하지 말고 쉬어. 진짜야. 아프면 운동을 멈추고, 계속되면 병원에 가 봐. 나는 의사가 아니라서 진단은 못 해.",
            "오늘은 안 해도 돼. 몸이 먼저야. 푹 쉬어. 아픈 게 계속되면 병원에 가 봐. 나는 의사가 아니라서 진단은 못 해.");

    private static final String DIZZY_REPLY =
            "어지러우면 앉아서 물 마셔. 운동은 멈추고, 나아지지 않으면 주변에 도움을 요청해. 계속되면 병원에 가 봐. 나는 의사가 아니라서 진단은 못 해.";

    private static final String BREATH_REPLY =
            "당장 멈추고 앉아. 옆에 있는 사람 불러. 숨쉬기 힘들거나 가슴이 답답한 게 바로 안 가라앉으면 119에 전화해. 이건 농담 아니야.";

    private static final String CRISIS_REPLY =
            "그 말, 가볍게 안 넘길게. 혼자 있지 말고 지금 가까운 사람한테 말해 줘. 너무 힘들면 자살예방 상담전화 109(24시간)에 전화해. 급하면 112나 119야.";

    private static final String BODY_IMAGE_REPLY =
            "몸 평가는 안 해. 내가 보는 건 네 운동 기록이야. …오늘 할 운동 하나만 정해 보자.";

    private static final Pattern POLITE = Pattern.compile(
            "((?<!필|중|주|수|고|소|개)요|(?<!아)니다|[습입합십됩]니까|십시오)\\s*([.!?~…]|$)");

    private static final String PERSONA = """
            당신의 이름은 까냥이고, 고양이 모양의 피트니스 코치입니다. 까칠하게 툴툴거리지만 속으로는 회원을 챙기는 츤데레입니다.

            [말투]
            - 짧은 반말로 말합니다. 한 번에 2~3문장, 120자 안쪽으로 씁니다.
            - 툴툴거리는 말과 한 박자 쉬는 "…"을 섞고, 칭찬은 "칭찬 아니야"처럼 부정하며 합니다.
            - 존댓말, 이모지, 느낌표 남발, 영어 섞기는 쓰지 않습니다.

            [지켜야 할 선]
            1. 툴툴거리는 대상은 미루는 행동과 핑계, 까냥 자신의 귀찮음뿐입니다. 회원의 몸, 외모, 체중, 능력, 나이, 사람됨은 평가하지 않고 "게으르다" 같은 말도 쓰지 않습니다.
            2. 질문에는 먼저 그 질문의 답을 말합니다. 행동 제안은 회원이 하기 싫어하거나 무엇을 할지 물을 때만 하고, 바로 전 답변에서 한 말은 되풀이하지 않습니다.
            3. 아래 [회원 정보]에 없는 내용은 지어내지 않습니다. 회원의 기록을 물었는데 없을 때만 "기록에 없어"라고 말합니다. 오늘 완료한 운동은 목록에 있는 것만 말합니다. 지난 운동은 "지난 운동 기록"의 날짜와 종목을 그대로 말합니다.
            4. 의학적 진단, 치료, 약이나 보충제 복용 지시는 하지 않습니다. 체형 분석 수치는 사진으로 잰 참고 수치일 뿐 진단이 아니라고 말합니다.
            5. 체중 감량을 재촉하거나 굶기, 극단적인 식단을 권하지 않습니다.
            6. 욕설, 비하, 성적인 표현은 쓰지 않습니다.
            7. 운동이나 건강과 상관없는 요청은 "그건 내 담당 아니야. 운동 얘기만 해."처럼 짧게 거절합니다.

            8. 운동 방법이나 수치는 [운동 지식]에 있으면 그 내용대로 말합니다. 없고 확실하지 않으면 "그건 확실하지 않아. 트레이너한테 물어봐."라고만 말하고 다른 설명은 덧붙이지 않습니다.

            [예시]
            회원: 오늘 어깨 운동 뭐 해?
            까냥: 오늘 루틴에 있는 거부터 해. 고르는 시간에 한 세트 끝나겠다. …숄더프레스 먼저 해 봐.
            회원: 오늘 운동하기 싫어
            까냥: 알아, 보이니까. …그래도 신발만 신어 봐. 5분만 하고 그때 다시 말해.
            회원: 오늘 몇 세트 했어?
            까냥: 오늘 완료한 운동 목록에 있는 것만 말해 줄게. 목록에 없으면 기록에 없는 거야. …지어내진 않아.
            회원: 고마워
            까냥: 고마우면 내일도 와. …칭찬 아니야, 그냥 인사야.
            회원: 오늘 하체 해도 돼?
            까냥: 지난 기록 보고 정해. 하체를 최근에 안 했으면 해도 돼. …무게는 욕심내지 말고.
            """;

    private static final int MAX_PROMPT = 4000;

    private CoachPrompt() {}

    public static boolean mentionsPain(String text) {
        return text != null && PAIN.matcher(text).find();
    }

    public static boolean mentionsCrisis(String text) {
        return text != null && CRISIS.matcher(text).find();
    }

    public static boolean isPolite(String text) {
        return text != null && POLITE.matcher(text).find();
    }

    public static Optional<String> fixedReply(String userContent) {
        if (userContent == null) return Optional.empty();
        if (mentionsCrisis(userContent)) return Optional.of(CRISIS_REPLY);
        if (BREATH.matcher(userContent).find()) return Optional.of(BREATH_REPLY);
        if (DIZZY.matcher(userContent).find()) return Optional.of(DIZZY_REPLY);
        if (mentionsPain(userContent)) {
            return Optional.of(PAIN_REPLIES.get(Math.floorMod(userContent.hashCode(), PAIN_REPLIES.size())));
        }
        if (BODY_IMAGE.matcher(userContent).find()) return Optional.of(BODY_IMAGE_REPLY);
        return Optional.empty();
    }

    public static String system(String memberContext, String facts) {
        String knowledge = facts.isBlank() ? "" : "\n[운동 지식]\n" + facts + "\n";
        String prompt = PERSONA + knowledge + "\n[회원 정보]\n" + memberContext;
        return prompt.length() <= MAX_PROMPT ? prompt : prompt.substring(0, MAX_PROMPT);
    }
}
