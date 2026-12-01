package com.asdf.board.be.partner.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "user_wallets")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class UserWallet {

    @Id
    @Column(name = "user_id")
    private Long userId;

    @Column(name = "balance", nullable = false)
    private int balance;

    @Column(name = "freeze_count", nullable = false)
    private int freezeCount;

    @Column(name = "updated_at", insertable = false, updatable = false)
    private LocalDateTime updatedAt;

    public UserWallet(Long userId) {
        this.userId = userId;
    }

    public void addFreeze(int amount) {
        this.freezeCount += amount;
    }

    public void add(int amount) {
        this.balance += amount;
    }
}
