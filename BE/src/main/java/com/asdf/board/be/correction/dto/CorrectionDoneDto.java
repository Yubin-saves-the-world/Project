package com.asdf.board.be.correction.dto;

import io.swagger.v3.oas.annotations.media.Schema;

public record CorrectionDoneDto(
        @Schema(description = "교정 운동 ID") Long correctionId,
        @Schema(description = "오늘 완료했는지") boolean doneToday,
        @Schema(description = "최근 7일 중 교정 운동을 한 날 수") int weekDoneDays
) {
}
