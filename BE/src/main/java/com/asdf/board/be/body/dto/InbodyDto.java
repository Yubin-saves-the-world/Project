package com.asdf.board.be.body.dto;

import com.asdf.board.be.body.entity.InbodyRecord;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;

public record InbodyDto(
        Long inbodyId,
        LocalDate measuredOn,
        BigDecimal weightKg,
        BigDecimal skeletalMuscleKg,
        BigDecimal bodyFatKg,
        BigDecimal bodyFatPercent,
        BigDecimal leanMassKg,
        Integer bmrKcal,
        Integer visceralFatLevel,
        Integer inbodyScore,
        String source,
        boolean hasPhoto
) {
    public static InbodyDto from(InbodyRecord r) {
        BigDecimal lean = r.leanMassKg();
        return new InbodyDto(r.getId(), r.getMeasuredOn(), r.getWeightKg(), r.getSkeletalMuscleKg(), r.getBodyFatKg(),
                r.fatPercent(), lean == null ? null : lean.setScale(1, RoundingMode.HALF_UP), r.getBmrKcal(),
                r.getVisceralFatLevel(), r.getInbodyScore(), r.getSource().name(), r.getPhotoKey() != null);
    }
}
