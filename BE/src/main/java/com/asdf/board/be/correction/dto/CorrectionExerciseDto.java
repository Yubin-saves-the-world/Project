package com.asdf.board.be.correction.dto;

import io.swagger.v3.oas.annotations.media.Schema;

public record CorrectionExerciseDto(
        @Schema(description = "교정 운동 ID") Long correctionId,
        @Schema(description = "대상 항목") String targetIssue,
        @Schema(description = "이름") String name,
        @Schema(description = "수행 시간 또는 횟수") String durationOrReps,
        @Schema(description = "시범 영상. 없으면 null") String mediaUrl,
        @Schema(description = "버티는 동작의 타이머 초. 반복 동작이면 null") Integer holdSeconds,
        @Schema(description = "대략 걸리는 시간(분)") Integer minutes,
        @Schema(description = "오늘 완료했는지") boolean doneToday
) {
}
