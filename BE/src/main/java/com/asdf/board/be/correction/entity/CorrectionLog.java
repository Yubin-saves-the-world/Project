package com.asdf.board.be.correction.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.time.LocalDateTime;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "correction_logs")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class CorrectionLog {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "log_id")
    private Long id;

    @Column(name = "user_id", nullable = false)
    private Long userId;

    @Column(name = "correction_id", nullable = false)
    private Long correctionId;

    @Column(name = "done_date", nullable = false)
    private LocalDate doneDate;

    @Column(name = "created_at", nullable = false, insertable = false, updatable = false)
    private LocalDateTime createdAt;

    public CorrectionLog(Long userId, Long correctionId, LocalDate doneDate) {
        this.userId = userId;
        this.correctionId = correctionId;
        this.doneDate = doneDate;
    }
}
