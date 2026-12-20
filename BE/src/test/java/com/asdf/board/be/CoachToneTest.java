package com.asdf.board.be;

import com.asdf.board.be.coach.CoachPrompt;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import static org.assertj.core.api.Assertions.assertThat;

class CoachToneTest {

    @ParameterizedTest
    @ValueSource(strings = {"아침이 좋아요! 그때 해.", "오늘은 쉬세요", "1세트입니다.", "힘드십니까?", "알겠어요…"})
    void 존댓말을_알아본다(String text) {
        assertThat(CoachPrompt.isPolite(text)).isTrue();
    }

    @ParameterizedTest
    @ValueSource(strings = {"고마우면 내일도 와.", "몸이 깨어나니까…", "물도 필요.", "운동했으니까.", "기록에 없어. …지어내진 않아.", "가니까.", "그건 아니다."})
    void 반말은_그대로_둔다(String text) {
        assertThat(CoachPrompt.isPolite(text)).isFalse();
    }
}
