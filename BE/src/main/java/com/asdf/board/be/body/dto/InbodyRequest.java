package com.asdf.board.be.body.dto;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import java.math.BigDecimal;
import java.time.LocalDate;

public record InbodyRequest(
        LocalDate measuredOn,
        @NotNull(message = "체중을 입력해 주세요.")
        @DecimalMin(value = "20", message = "체중은 20~300kg 사이로 입력해 주세요.")
        @DecimalMax(value = "300", message = "체중은 20~300kg 사이로 입력해 주세요.")
        BigDecimal weightKg,
        @DecimalMin(value = "5", message = "골격근량은 5~100kg 사이로 입력해 주세요.")
        @DecimalMax(value = "100", message = "골격근량은 5~100kg 사이로 입력해 주세요.")
        BigDecimal skeletalMuscleKg,
        @DecimalMin(value = "1", message = "체지방량은 1~200kg 사이로 입력해 주세요.")
        @DecimalMax(value = "200", message = "체지방량은 1~200kg 사이로 입력해 주세요.")
        BigDecimal bodyFatKg,
        @DecimalMin(value = "2", message = "체지방률은 2~70% 사이로 입력해 주세요.")
        @DecimalMax(value = "70", message = "체지방률은 2~70% 사이로 입력해 주세요.")
        BigDecimal bodyFatPercent,
        @Min(value = 500, message = "기초대사량은 500~4000kcal 사이로 입력해 주세요.")
        @Max(value = 4000, message = "기초대사량은 500~4000kcal 사이로 입력해 주세요.")
        Integer bmrKcal,
        @Min(value = 1, message = "내장지방 레벨은 1~30 사이로 입력해 주세요.")
        @Max(value = 30, message = "내장지방 레벨은 1~30 사이로 입력해 주세요.")
        Integer visceralFatLevel,
        @Min(value = 0, message = "인바디 점수는 0~100 사이로 입력해 주세요.")
        @Max(value = 100, message = "인바디 점수는 0~100 사이로 입력해 주세요.")
        Integer inbodyScore,
        @Pattern(regexp = "manual|photo", message = "source는 manual 또는 photo예요.")
        String source
) {
}
