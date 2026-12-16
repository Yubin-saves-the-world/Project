package com.asdf.board.be.correction.dto;

import io.swagger.v3.oas.annotations.media.Schema;

public record PostureDiagnosisDto(
        @Schema(description = "항목 (shoulder_tilt, pelvis_tilt, neck_forward)") String issue,
        @Schema(description = "화면 이름") String label,
        @Schema(description = "최근 분석 각도(도). 측정 못 했으면 null") Double valueDeg,
        @Schema(description = "그 전 분석 각도(도). 없으면 null") Double previousDeg,
        @Schema(description = "good: 2.5° 미만, caution: 2.5~5°, high: 5° 이상, reference: 기준이 없어 참고만, unknown: 측정 못 함") String level
) {
}
