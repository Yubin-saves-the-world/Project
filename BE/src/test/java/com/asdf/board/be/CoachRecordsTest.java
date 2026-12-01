package com.asdf.board.be;

import com.asdf.board.be.coach.CoachRecords;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class CoachRecordsTest {

    private final LocalDate today = LocalDate.of(2026, 11, 29);

    private LocalDate day(int d) {
        return LocalDate.of(2026, 11, d);
    }

    private CoachRecords records(LocalDate... workouts) {
        return new CoachRecords(today, List.of(workouts), List.of());
    }

    @Test
    void 쉰_날과_마지막_운동일을_계산해_답한다() {
        CoachRecords r = records(day(23), day(24), day(26));
        for (String q : new String[]{"지금 내가 운동을 몇일동안 쉬었어?", "내가 운동을 몇일동안 하지 않았어?", "내가 마지막으로 운동한 날짜가 언제야"}) {
            assertThat(r.answer(q)).hasValueSatisfying(a -> assertThat(a).contains("11월 26일(목)").contains("3일 전").contains("2일 비었"));
        }
    }

    @Test
    void 어제나_오늘_운동했으면_쉬지_않았다고_답한다() {
        assertThat(records(day(28)).answer("며칠 쉬었어?")).hasValueSatisfying(a -> assertThat(a).contains("어제도 했어"));
        assertThat(records(day(29)).answer("며칠 쉬었어?")).hasValueSatisfying(a -> assertThat(a).contains("오늘 운동했잖아"));
    }

    @Test
    void 연속_일수는_보호한_날을_세지_않고_이어준다() {
        CoachRecords r = new CoachRecords(today, List.of(day(26), day(27)), List.of(day(28)));

        assertThat(r.streak()).isEqualTo(2);
        assertThat(r.answer("나 지금 연속 며칠이야?")).hasValueSatisfying(a -> assertThat(a).contains("2일 연속"));
    }

    @Test
    void 이번_주_횟수는_월요일부터_센다() {
        assertThat(records(day(22), day(23), day(26)).answer("이번 주에 몇 번 운동했어?"))
                .hasValueSatisfying(a -> assertThat(a).contains("2일"));
    }

    @Test
    void 기록이_없으면_없다고_답한다() {
        assertThat(records().answer("마지막 운동 언제야")).hasValueSatisfying(a -> assertThat(a).contains("기록이 없어"));
        assertThat(records().summary()).contains("없음");
    }

    @Test
    void 조언이나_부위별_질문은_모델에게_맡긴다() {
        CoachRecords r = records(day(26));
        for (String q : new String[]{"며칠 쉬어야 해?", "하체 마지막으로 언제 했어?", "오늘 뭐 해?", "연속으로 해도 돼?", "운동 추천해줘"}) {
            assertThat(r.answer(q)).isEmpty();
        }
    }
}
