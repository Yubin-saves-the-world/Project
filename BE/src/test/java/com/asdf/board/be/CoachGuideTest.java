package com.asdf.board.be;

import com.asdf.board.be.coach.CoachGuide;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class CoachGuideTest {

    @ParameterizedTest
    @CsvSource({
            "바벨 스쿼트 자세 알려줘, 발끝과 같은 방향",
            "레그 프레스 어떻게 해?, 등받이에 붙여",
            "푸쉬업 팔꿈치 각도는?, 45도",
            "플랭크 할 때 허리가 자꾸 내려가, 배와 엉덩이에 힘줘야",
            "체스트 프레스 머신 어떻게 써?, 의자를 맞추고",
            "덤벨 벤치프레스 방법 알려줘, 날개뼈를 모아",
            "바벨 오버헤드 프레스 자세, 허리가 젖혀지지 않게",
            "사이드 레터럴 레이즈 어디까지 올려?, 어깨 높이까지만",
            "레그 레이즈 어떻게 해?, 허리를 바닥에 붙이고",
            "스쿼트 할 때 숨은 어떻게 쉬어?, 힘쓸 때 내쉬고",
            "벤치프레스 무게 언제 올려?, 2~10%",
            "세트 사이에 얼마나 쉬어야 해?, 2~3분",
            "근육 키우려면 몇 회씩 해야 해?, 6~12회",
            "일주일에 몇 번 운동해야 돼?, 주 2~3회",
            "단백질 얼마나 먹어야 해?, 1.4~2g",
            "운동 전에 스트레칭 해야 해?, 5~10분",
            "유산소랑 근력 중에 뭐 먼저 해?, 목표인 쪽을 먼저",
            "집에서 기구 없이 가슴 운동 뭐 해?, 푸시업 해",
            "하체 운동 추천해줘, 레그 프레스",
            "스쿼트 대신 할 만한 거 있어?, 레그 프레스",
            "오늘 어깨 운동 뭐 해?, 숄더 프레스 머신",
            "턱걸이 하나도 못하는데 어떻게 늘려?, 랫 풀다운",
            "벤치 할 때 손목이 꺾여, 팔뚝과 일직선",
            "살 빼려면 뭐부터 해?, 굶지 말고",
            "운동 끝나고 뭐 해야 해?, 천천히 걸어서",
            "불가리안 스플릿 스쿼트 자세 알려줘, 정확히 몰라",
            "케틀벨 스윙 어떻게 해?, 정확히 몰라",
            "레그 컬 자세 알려줘, 정확히 몰라",
            "잠 못 잤는데 운동해도 돼?, 가볍게만",
            "전완근을 키울 때 도움이 되는 운동에는 뭐가 있어, 리스트 컬",
            "종아리를 키울 수 있는 운동, 카프 레이즈",
            "복근을 만들 수 있는 운동, 크런치",
            "등을 키우는 운동, 랫 풀다운",
            "추천하는 홈트, '바디웨이트 스쿼트, 푸시업, 플랭크'",
            "추천하는 맨몸운동, '바디웨이트 스쿼트, 푸시업, 플랭크'",
            "운동 추천해줘, 부위를 말하면",
            "카프 레이즈 자세 알려줘, 뒤꿈치를 끝까지",
            "근육통 있는데 운동해도 돼?, 다른 부위"})
    void 질문에_맞는_설명을_준다(String question, String expected) {
        assertThat(CoachGuide.answer(question)).hasValueSatisfying(a -> assertThat(a).contains(expected));
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "스쿼트 하기 싫어", "오늘 스쿼트 몇 세트 했어?", "지난주 벤치프레스 기록 알려줘", "오늘 루틴 어떻게 해?",
            "단백질 보충제 먹어도 돼?", "몸무게 언제 늘려?", "숨이 안 쉬어져", "고마워", "수학 숙제 풀어줘",
            "친구랑 싸웠는데 어떻게 해?", "오늘 하체 운동 해도 돼?", "기다리는 중이야", "자세 교정 프로그램 알려줘", ""})
    void 설명할_질문이_아니면_답하지_않는다(String question) {
        assertThat(CoachGuide.answer(question)).isEmpty();
    }

    @Test
    void 계획을_물을_때만_루틴을_읽는다() {
        assertThat(CoachGuide.planDay("오늘의 운동플랜")).contains(0);
        assertThat(CoachGuide.planDay("내일 루틴 뭐야?")).contains(1);
        assertThat(CoachGuide.planDay("오늘 운동 너무 힘들었어 내일 플랜은 쉬고싶어")).isEmpty();
        assertThat(CoachGuide.planDay("오늘 어깨 운동 뭐 해?")).isEmpty();
        assertThat(CoachGuide.plan(0, List.of("푸시업 3세트 10회"))).contains("오늘 루틴은 푸시업 3세트 10회");
    }

    @Test
    void 두_종목을_물으면_둘_다_설명한다() {
        assertThat(CoachGuide.answer("스쿼트랑 런지 자세 알려줘"))
                .hasValueSatisfying(a -> assertThat(a).contains("발끝과 같은 방향").contains("뒷무릎"));
    }
}
