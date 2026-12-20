package com.asdf.board.be.correction.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import java.time.LocalDateTime;
import java.util.List;

public record CorrectionListDto(
        @Schema(description = "기준이 된 최근 사진 분석. 분석이 없으면 null") Long analysisId,
        @Schema(description = "최근 분석 완료 시각. 없으면 null") LocalDateTime analyzedAt,
        @Schema(description = "자세 진단. 분석이 없으면 빈 목록") List<PostureDiagnosisDto> diagnosis,
        @Schema(description = "target_issue를 주면 그 항목의 운동, 없으면 주의 이상인 항목의 운동 (항목별 최대 3개)") List<CorrectionExerciseDto> items,
        @Schema(description = "오늘의 교정 루틴 (최대 3개). 주의 항목을 먼저, 없으면 항목별 기본 스트레칭") List<CorrectionExerciseDto> today,
        @Schema(description = "오늘의 교정 루틴 예상 시간(분)") int todayMinutes,
        @Schema(description = "최근 7일 중 교정 운동을 한 날 수") int weekDoneDays
) {
}
