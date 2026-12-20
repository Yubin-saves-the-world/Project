package com.asdf.board.be.partner.entity;

import jakarta.persistence.*;
import java.time.LocalDate;
import java.time.LocalDateTime;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "streak_freeze_uses")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class StreakFreezeUse {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "use_id")
    private Long id;

    @Column(name = "user_id", nullable = false)
    private Long userId;

    @Column(name = "protected_date", nullable = false)
    private LocalDate protectedDate;

    @Column(name = "used_at", insertable = false, updatable = false)
    private LocalDateTime usedAt;

    public StreakFreezeUse(Long userId, LocalDate protectedDate) {
        this.userId = userId;
        this.protectedDate = protectedDate;
    }
}
