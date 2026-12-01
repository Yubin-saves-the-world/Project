package com.asdf.board.be.partner.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "gem_ledger")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class GemLedger {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "ledger_id")
    private Long id;

    @Column(name = "user_id", nullable = false)
    private Long userId;

    @Column(name = "delta", nullable = false)
    private int delta;

    @Column(name = "balance_after", nullable = false)
    private int balanceAfter;

    @Column(name = "reason", nullable = false, length = 20)
    private String reason;

    @Column(name = "dedupe_key", nullable = false, length = 100)
    private String dedupeKey;

    @Column(name = "created_at", nullable = false)
    private LocalDateTime createdAt;

    public GemLedger(Long userId, int delta, int balanceAfter, String reason, String dedupeKey, LocalDateTime createdAt) {
        this.userId = userId;
        this.delta = delta;
        this.balanceAfter = balanceAfter;
        this.reason = reason;
        this.dedupeKey = dedupeKey;
        this.createdAt = createdAt;
    }
}
