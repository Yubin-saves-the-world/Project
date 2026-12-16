package com.asdf.board.be.body.entity;

import com.asdf.board.be.global.entity.BaseCreatedEntity;
import com.asdf.board.be.user.entity.User;
import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDate;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "inbody_records")
@Getter
@Setter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class InbodyRecord extends BaseCreatedEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Setter(AccessLevel.NONE)
    @Column(name = "inbody_id")
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @Column(name = "measured_on", nullable = false)
    private LocalDate measuredOn;

    @Column(name = "weight_kg", nullable = false, precision = 5, scale = 1)
    private BigDecimal weightKg;

    @Column(name = "skeletal_muscle_kg", precision = 5, scale = 1)
    private BigDecimal skeletalMuscleKg;

    @Column(name = "body_fat_kg", precision = 5, scale = 1)
    private BigDecimal bodyFatKg;

    @Column(name = "body_fat_percent", precision = 4, scale = 1)
    private BigDecimal bodyFatPercent;

    @Column(name = "bmr_kcal")
    private Integer bmrKcal;

    @Column(name = "visceral_fat_level")
    private Integer visceralFatLevel;

    @Column(name = "inbody_score")
    private Integer inbodyScore;

    @Enumerated(EnumType.STRING)
    @Column(name = "source", nullable = false, length = 10)
    private Source source;

    @Column(name = "photo_key")
    private String photoKey;

    @Column(name = "photo_content_type", length = 20)
    private String photoContentType;

    @Builder
    private InbodyRecord(User user, LocalDate measuredOn, BigDecimal weightKg, BigDecimal skeletalMuscleKg,
                         BigDecimal bodyFatKg, BigDecimal bodyFatPercent, Integer bmrKcal,
                         Integer visceralFatLevel, Integer inbodyScore, Source source) {
        this.user = user;
        this.measuredOn = measuredOn;
        this.weightKg = weightKg;
        this.skeletalMuscleKg = skeletalMuscleKg;
        this.bodyFatKg = bodyFatKg;
        this.bodyFatPercent = bodyFatPercent;
        this.bmrKcal = bmrKcal;
        this.visceralFatLevel = visceralFatLevel;
        this.inbodyScore = inbodyScore;
        this.source = source == null ? Source.manual : source;
    }

    public BigDecimal leanMassKg() {
        if (bodyFatKg != null) return weightKg.subtract(bodyFatKg);
        if (bodyFatPercent != null) {
            return weightKg.subtract(weightKg.multiply(bodyFatPercent).divide(BigDecimal.valueOf(100)));
        }
        return null;
    }

    public BigDecimal fatPercent() {
        if (bodyFatPercent != null) return bodyFatPercent;
        if (bodyFatKg != null && weightKg.signum() > 0) {
            return bodyFatKg.multiply(BigDecimal.valueOf(100)).divide(weightKg, 1, java.math.RoundingMode.HALF_UP);
        }
        return null;
    }

    public enum Source { manual, photo }
}
