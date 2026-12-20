package com.asdf.board.be.coach;

import java.util.List;
import java.util.Optional;
import java.util.regex.Pattern;
import java.util.stream.Collectors;

public final class CoachGuide {

    private record Entry(Pattern pattern, String reply) {}

    private static final int MAX_EXERCISES = 2;

    private static final Pattern FORM = Pattern.compile(
            "자세|어떻게|방법|하는법|각도|위치|무릎|허리|팔꿈치|어깨는|손목|등은|시선|어디|힘줘|힘이|자극|내려가|올라가|올려|내려|알려|설명|맞아|맞나|주의");
    private static final Pattern NOT_GUIDE = Pattern.compile(
            "했어|했지|했나|했더라|기록|싫|귀찮|루틴|보충제|쉐이크|셰이크|파우더|프로틴");

    private static final List<Entry> EXERCISES = List.of(
            entry("레그프레스", "발판에 발을 어깨너비로 두고, 엉덩이와 허리는 등받이에 붙여. 무릎은 발끝 방향으로 굽히고, 밀 때 끝까지 잠그지 마. …허리가 뜨면 너무 깊은 거야."),
            entry("(?<!스플릿)스쿼트", "발은 어깨너비, 무릎은 발끝과 같은 방향으로 굽혀. 안으로 모이게 두지 마. 허리는 곧게 펴고 발바닥 전체로 밀어 일어나. …깊이보다 자세가 먼저야."),
            entry("런지", "한 발을 넉넉히 앞에 두고 몸을 수직으로 내려. 앞무릎은 발끝 방향, 뒷무릎은 바닥에 닿기 직전까지. 앞발 전체로 밀어 올라와. …흔들리면 벽 잡고 해."),
            entry("데드리프트", "허리는 굽히지도 젖히지도 말고 곧게 유지해. 엉덩이를 뒤로 빼며 숙이고, 바는 다리에 가깝게 붙여 올려. …허리가 말리면 무게를 내려. 그게 맞아."),
            entry("푸시업|푸쉬업|팔굽혀펴기", "손은 어깨보다 조금 넓게, 팔꿈치는 몸통에서 45도쯤만 벌려. 머리부터 발끝까지 일직선으로 내려갔다 올라와. …힘들면 무릎 대고 해. 그것도 운동이야."),
            entry("턱걸이|풀업", "처음엔 랫 풀다운과 로우로 등 힘부터 길러. 그다음 발판 딛고 올라가서 천천히 내려오는 것만 반복해. 내려오는 걸 버티면 올라가는 힘도 늘어. …하나도 못 하는 건 시작점이야."),
            entry("체스트프레스", "손잡이가 가슴 높이에 오게 의자를 맞추고 등을 붙여. 어깨를 으쓱하지 말고 앞으로 밀어. 돌아올 때는 천천히. …팔꿈치는 끝까지 잠그지 마."),
            entry("벤치프레스|벤치(할때|에서)", "날개뼈를 모아 벤치에 붙이고 발은 바닥에 둬. 가슴 중앙까지 천천히 내리고, 팔꿈치는 옆으로 활짝 벌리지 말고 밀어 올려. 손목은 꺾지 말고 팔뚝과 일직선으로. …바벨이면 안전바나 봐줄 사람부터 챙겨."),
            entry("딥스", "손은 엉덩이 옆 벤치를 짚고, 엉덩이를 벤치 가까이 둬. 팔꿈치는 뒤로 굽혀 90도쯤까지만 내려가. …어깨가 불편하면 더 내려가지 마."),
            entry("랫풀다운|렛풀다운", "팔이 아니라 등에 힘줘. 가슴을 살짝 펴고 팔꿈치를 옆구리 쪽으로 내린다고 생각하면서 바를 쇄골 쪽으로 당겨. …몸을 뒤로 확 젖혀서 당기면 무게가 무거운 거야."),
            entry("로우(?!드)", "허리를 곧게 펴고 팔꿈치를 뒤로 보내며 배나 옆구리 쪽으로 당겨. 끝에서 날개뼈를 모으고 천천히 풀어. …몸을 흔들어 당기지 마. 다 보여."),
            entry("숄더프레스|오버헤드프레스|밀리터리프레스", "배와 엉덩이에 힘줘서 허리가 젖혀지지 않게 해. 어깨 높이에서 머리 위로 밀고 천천히 내려. …허리가 꺾이면 무게부터 줄여."),
            entry("레터럴레이즈|래터럴레이즈|사레레", "팔꿈치를 살짝 굽히고 어깨 높이까지만 올려. 어깨를 으쓱하지 말고 천천히 내려. …가벼운 무게로 해. 반동 쓰면 소용없어."),
            entry("(덤벨|해머|바벨|이두)컬", "팔꿈치는 옆구리에 고정하고 팔뚝만 움직여서 올려. 내릴 때는 천천히. …허리 튕겨서 올리는 건 세트로 안 쳐."),
            entry("푸시다운|푸쉬다운|삼두", "팔꿈치를 옆구리에 붙여 고정하고 아래로 눌러 팔을 펴. 돌아올 때 팔꿈치가 앞으로 따라가지 않게 천천히. …어깨로 누르지 마."),
            entry("플랭크", "팔꿈치는 어깨 바로 아래, 머리부터 발끝까지 일직선. 배와 엉덩이에 힘줘야 허리가 안 처져. …허리가 내려가면 거기서 끊고 쉬어. 짧게 여러 번이 나아."),
            entry("크런치|윗몸", "목을 당기지 말고 배를 말아서 날개뼈가 뜰 만큼만 올라와. 내려갈 때도 천천히 버텨. …손은 머리 받치는 용이야. 잡아당기는 거 아니야."),
            entry("레그레이즈", "허리를 바닥에 붙이고 다리를 올렸다가 천천히 내려. 허리가 뜨기 직전까지만 내리면 돼. …힘들면 무릎 굽혀서 해."));

    private static final List<Entry> TOPICS = List.of(
            entry("근육통|알이?배", "가벼운 근육통이면 다른 부위를 하거나 가볍게 움직여도 돼. 뻐근함이 심한 부위는 하루 이틀 쉬게 둬. …찌르듯 날카로우면 근육통이 아니야. 그땐 멈춰."),
            entry("(일주일|한주|주)에?몇(번|회|일)", "근력 운동은 주 2~3회부터 시작해. 같은 부위는 하루 이상 쉬게 하고. …많이 잡고 안 오는 것보다 적게 잡고 오는 게 나아."),
            entry("세트사이|쉬는시간|휴식시간|얼마나쉬", "스쿼트나 벤치프레스처럼 큰 운동은 2~3분, 팔이나 어깨 같은 작은 운동은 1~2분 쉬어. …핸드폰 보다가 10분 쉬지 말고."),
            entry("몇(회|번|개)씩|몇(회|번|개)(해야|하면|가)|몇세트|횟수", "근육을 키우려면 한 세트에 6~12회, 종목당 3세트쯤이 무난해. 마지막 두세 번이 힘든 무게로 골라. …자세 무너지면서 채운 횟수는 빼."),
            entry("단백질", "운동하는 사람은 보통 하루에 체중 1kg당 1.4~2g을 기준으로 잡아. 고기, 생선, 달걀, 콩으로 끼니마다 나눠 먹어. …신장 질환이 있으면 먼저 의사한테 물어봐."),
            entry("(스트레칭|워밍업|준비운동|몸풀기).*(전|후|먼저|해야|필요|언제)|(전|후)에?(스트레칭|워밍업|준비운동)", "운동 전에는 5~10분 가볍게 걷고 움직이면서 풀어. 가만히 오래 늘리는 스트레칭은 끝나고 해. …첫 세트는 가볍게. 그것도 준비운동이야."),
            entry("유산소.*(근력|웨이트|먼저|순서)|(근력|웨이트).*유산소", "목표인 쪽을 먼저 해. 근육이 목표면 근력 먼저, 오래달리기가 목표면 유산소 먼저. …모르겠으면 근력부터 해. 힘 있을 때 드는 게 안전해."),
            entry("(?<!몸)무게.*(언제|올려|올리|늘려|늘리)|증량", "목표 횟수를 자세 안 무너지고 한두 번 더 할 수 있으면 올려. 한 번에 2~10%, 작은 단위로만. …욕심내서 확 올리지 마."),
            entry("잠(을)?(못|안|거의|설)|잠이부족|수면부족|밤새|밤샜", "오늘은 쉬거나 가볍게만 해. 잠이 부족하면 자세가 흐트러져서 다치기 쉬워. 무거운 건 푹 자고 나서. …자는 것도 운동이야."),
            entry("살(을)?(빼|뺄)|다이어트|체지방.*(빼|줄이)|감량", "굶지 말고 천천히 가. 근력 운동 주 2~3회에 걷기 같은 유산소를 더하고, 끼니는 거르지 마. …급하게 빼는 방법은 안 알려줘."),
            entry("운동(끝나고|끝나면|후에|하고나서)(뭐|무엇|어떻게)|마무리운동|쿨다운", "5분쯤 천천히 걸어서 숨 고르고, 쓴 부위를 가볍게 늘려. 물 마시고 밥도 챙겨. …그리고 기록 남겨. 안 남기면 나는 몰라."),
            entry("(숨|호흡).*(어떻게|방법|쉬는법|언제)", "힘쓸 때 내쉬고, 돌아올 때 들이마셔. 스쿼트면 내려가며 들이마시고 올라오며 내쉬는 거야. …숨 참지 마. 세는 건 내가 할게."));

    private static final Pattern RECOMMEND = Pattern.compile("추천|뭐해|뭐하|뭐할|뭘해|뭘하|무슨운동|어떤운동|운동뭐|할만한|대신|대체");
    private static final Pattern NO_EQUIPMENT = Pattern.compile("집에서|홈트|맨몸|기구없|기구가없|도구없|장비없");

    private record Part(Pattern pattern, String withEquipment, String bodyweight) {}

    private static final List<Part> PARTS = List.of(
            new Part(Pattern.compile("가슴|벤치프레스|푸시업|체스트"),
                    "가슴이면 푸시업, 덤벨 벤치프레스, 체스트 프레스 머신이 있어. 처음이면 푸시업이나 머신부터 해.",
                    "가슴이면 푸시업 해. 힘들면 무릎 대고, 쉬우면 천천히 내려가. 3세트만."),
            new Part(Pattern.compile("하체|다리|허벅지|엉덩이|스쿼트|레그프레스|런지"),
                    "하체면 바디웨이트 스쿼트, 고블릿 스쿼트, 레그 프레스가 있어. 처음이면 맨몸 스쿼트로 자세부터 잡아.",
                    "하체면 바디웨이트 스쿼트 해. 익숙해지면 런지도 섞어. 3세트만."),
            new Part(Pattern.compile("어깨|숄더"),
                    "어깨면 숄더 프레스 머신, 덤벨 숄더 프레스, 사이드 레터럴 레이즈가 있어. 처음이면 머신부터 해.",
                    "맨몸 어깨 운동은 앱에 따로 없어. 푸시업이 어깨도 같이 써. 그거 3세트 해."),
            new Part(Pattern.compile("등운동|등은|광배|랫풀다운|턱걸이|로우"),
                    "등이면 랫 풀다운, 시티드 로우, 덤벨 로우가 있어. 처음이면 머신인 랫 풀다운부터 해.",
                    "맨몸 등 운동은 앱에 따로 없어. 덤벨 하나 있으면 덤벨 로우 해. 없으면 오늘은 플랭크로 코어나 잡아."),
            new Part(Pattern.compile("팔운동|팔은|이두|삼두"),
                    "팔이면 덤벨 컬, 해머 컬, 트라이셉스 푸시다운이 있어. 앞쪽 하나, 뒤쪽 하나 골라.",
                    "맨몸 팔 운동이면 벤치 딥스 해. 흔들리지 않는 의자나 벤치로. 3세트만."),
            new Part(Pattern.compile("복근|코어|뱃살|복부|배운동|플랭크|크런치"),
                    "코어면 플랭크, 크런치, 레그 레이즈가 있어. 처음이면 플랭크부터 짧게 해.",
                    "코어면 플랭크, 크런치, 레그 레이즈 다 맨몸으로 돼. 플랭크부터 짧게 해."));

    private static final String PART_TAIL = " …고르는 데 시간 쓰지 말고 하나 시작해.";

    private static final Pattern OTHER_MOVE = Pattern.compile(
            "(운동|동작|머신|기구).*자세|스쿼트|케틀벨|스윙|프레스|레이즈|익스텐션|플라이|스러스트|쓰러스트|브릿지|브리지|버피|스내치|클린|풀오버|슈러그|킥백|스텝업|크로스오버|(레그|케이블|리버스)컬|로우");
    private static final String UNKNOWN_MOVE =
            "그 동작은 정확히 몰라. 틀리게 가르치느니 안 해. 트레이너한테 물어봐. …앱 운동 목록에 있는 건 내가 알려줄게.";

    private CoachGuide() {}

    public static Optional<String> answer(String question) {
        String text = compact(question);
        if (text.isEmpty() || NOT_GUIDE.matcher(text).find()) return Optional.empty();
        if (FORM.matcher(text).find()) {
            List<Entry> topics = match(TOPICS, text);
            List<Entry> found = match(EXERCISES, text);
            if (!found.isEmpty() && topics.isEmpty()) return Optional.of(join(found));
            if (found.isEmpty() && topics.isEmpty() && OTHER_MOVE.matcher(text).find()) return Optional.of(UNKNOWN_MOVE);
        }
        Optional<String> topic = match(TOPICS, text).stream().findFirst().map(Entry::reply);
        return topic.isPresent() ? topic : recommend(text);
    }

    private static Optional<String> recommend(String text) {
        if (!RECOMMEND.matcher(text).find()) return Optional.empty();
        return PARTS.stream().filter(p -> p.pattern().matcher(text).find()).findFirst()
                .map(p -> (NO_EQUIPMENT.matcher(text).find() ? p.bodyweight() : p.withEquipment()) + PART_TAIL);
    }

    public static String facts(String question) {
        String text = compact(question);
        String found = join(match(EXERCISES, text));
        String topics = join(match(TOPICS, text));
        return (found + "\n" + topics).strip();
    }

    private static List<Entry> match(List<Entry> entries, String text) {
        return entries.stream().filter(e -> e.pattern().matcher(text).find()).limit(MAX_EXERCISES).toList();
    }

    private static String join(List<Entry> entries) {
        return entries.stream().map(Entry::reply).collect(Collectors.joining("\n"));
    }

    private static String compact(String text) {
        return text == null ? "" : text.replaceAll("\\s+", "");
    }

    private static Entry entry(String pattern, String reply) {
        return new Entry(Pattern.compile(pattern), reply);
    }
}
