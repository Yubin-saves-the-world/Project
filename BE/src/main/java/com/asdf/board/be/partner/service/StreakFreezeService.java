package com.asdf.board.be.partner.service;

import com.asdf.board.be.global.exception.ApiException;
import com.asdf.board.be.global.exception.ErrorCode;
import com.asdf.board.be.partner.entity.StreakFreezeUse;
import com.asdf.board.be.partner.entity.UserWallet;
import com.asdf.board.be.partner.repository.GemLedgerRepository;
import com.asdf.board.be.partner.repository.StreakFreezeUseRepository;
import com.asdf.board.be.workout.repository.WorkoutLogRepository;
import java.time.LocalDate;
import java.util.HashSet;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class StreakFreezeService {

    public static final int PRICE = 120;
    public static final int MAX_HELD = 2;
    public static final int LOOKBACK_DAYS = 100;

    private final GemService gemService;
    private final GemLedgerRepository ledgerRepository;
    private final StreakFreezeUseRepository useRepository;
    private final WorkoutLogRepository workoutLogRepository;

    public record Status(int owned, List<LocalDate> protectedDates, Optional<LocalDate> appliedDate) {}

    @Transactional
    public void buy(Long userId, String requestKey) {
        if (requestKey == null || requestKey.isBlank() || requestKey.length() > 64) {
            throw new ApiException(ErrorCode.VALIDATION_FAILED);
        }
        UserWallet wallet = gemService.lockWallet(userId);
        String dedupe = "freeze:" + requestKey;
        if (ledgerRepository.existsByUserIdAndReasonAndDedupeKey(userId, GemService.SHOP_FREEZE, dedupe)) return;
        if (wallet.getFreezeCount() >= MAX_HELD) throw new ApiException(ErrorCode.FREEZE_LIMIT);
        if (wallet.getBalance() < PRICE) throw new ApiException(ErrorCode.INSUFFICIENT_GEMS);
        gemService.spend(userId, wallet, PRICE, GemService.SHOP_FREEZE, dedupe);
        wallet.addFreeze(1);
    }

    @Transactional(readOnly = true)
    public Status status(Long userId, LocalDate today) {
        int owned = gemService.freezeCount(userId);
        return new Status(owned, useRepository.datesSince(userId, today.minusDays(LOOKBACK_DAYS)), Optional.empty());
    }

    @Transactional
    public Status use(Long userId, LocalDate today) {
        UserWallet wallet = gemService.lockWallet(userId);
        if (wallet.getFreezeCount() <= 0) throw new ApiException(ErrorCode.FREEZE_NONE);
        LocalDate gap = today.minusDays(1);
        LocalDate before = today.minusDays(2);
        Set<LocalDate> worked = new HashSet<>(workoutLogRepository.completedDates(userId, before, gap));
        boolean gapCovered = worked.contains(gap) || useRepository.existsByUserIdAndProtectedDate(userId, gap);
        boolean beforeCovered = worked.contains(before) || useRepository.existsByUserIdAndProtectedDate(userId, before);
        if (gapCovered || !beforeCovered) throw new ApiException(ErrorCode.FREEZE_NOT_NEEDED);
        useRepository.save(new StreakFreezeUse(userId, gap));
        wallet.addFreeze(-1);
        return new Status(wallet.getFreezeCount(), useRepository.datesSince(userId, today.minusDays(LOOKBACK_DAYS)), Optional.of(gap));
    }
}
