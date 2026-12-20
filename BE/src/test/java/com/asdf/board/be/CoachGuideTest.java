package com.asdf.board.be;

import com.asdf.board.be.coach.CoachGuide;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;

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
            "근육통 있는데 운동해도 돼?, 다른 부위"})
    void 질문에_맞는_설명을_준다(String question, String expected) {
        assertThat(CoachGuide.answer(question)).hasValueSatisfying(a -> assertThat(a).contains(expected));
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "스쿼트 하기 싫어", "오늘 스쿼트 몇 세트 했어?", "지난주 벤치프레스 기록 알려줘", "오늘 루틴 어떻게 해?",
            "단백질 보충제 먹어도 돼?", "몸무게 언제 늘려?", "숨이 안 쉬어져", "고마워", "수학 숙제 풀어줘",
            "친구랑 싸웠는데 어떻게 해?", "자세 교정 프로그램 알려줘", ""})
    void 설명할_질문이_아니면_답하지_않는다(String question) {
        assertThat(CoachGuide.answer(question)).isEmpty();
    }

    @Test
    void 두_종목을_물으면_둘_다_설명한다() {
        assertThat(CoachGuide.answer("스쿼트랑 런지 자세 알려줘"))
                .hasValueSatisfying(a -> assertThat(a).contains("발끝과 같은 방향").contains("뒷무릎"));
    }
}
