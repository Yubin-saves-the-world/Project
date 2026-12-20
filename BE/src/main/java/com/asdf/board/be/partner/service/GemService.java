package com.asdf.board.be.partner.service;

import com.asdf.board.be.partner.entity.GemLedger;
import com.asdf.board.be.partner.entity.UserWallet;
import com.asdf.board.be.partner.repository.GemLedgerRepository;
import com.asdf.board.be.partner.repository.UserWalletRepository;
import java.util.Collection;
import java.time.LocalDate;
import java.time.LocalDateTime;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class GemService {

    public static final String SET_COMPLETE = "set_complete";
    public static final String ROUTINE_COMPLETE = "routine_complete";
    public static final String SHOP_COUPON = "shop_coupon";
    public static final String SHOP_FREEZE = "shop_freeze";

    public static final int SET_REWARD = 2;
    public static final int ROUTINE_REWARD = 20;
    public static final int SET_DAILY_CAP = 40;
    public static final int DAILY_CAP = 80;

    private final UserWalletRepository walletRepository;
    private final GemLedgerRepository ledgerRepository;

    @Transactional(propagation = Propagation.REQUIRED)
    public UserWallet lockWallet(Long userId) {
        walletRepository.createIfAbsent(userId);
        return walletRepository.findForUpdate(userId).orElseThrow();
    }

    @Transactional(readOnly = true)
    public int balance(Long userId) {
        return walletRepository.findById(userId).map(UserWallet::getBalance).orElse(0);
    }

    @Transactional(readOnly = true)
    public int freezeCount(Long userId) {
        return walletRepository.findById(userId).map(UserWallet::getFreezeCount).orElse(0);
    }

    @Transactional
    public int awardSet(Long userId, Long setId) {
        return award(userId, SET_COMPLETE, "set:" + setId, SET_REWARD, SET_DAILY_CAP);
    }

    @Transactional(readOnly = true)
    public int earnedForSets(Long userId, Collection<Long> setIds) {
        if (setIds.isEmpty()) return 0;
        return ledgerRepository.sumByKeys(userId, SET_COMPLETE, setIds.stream().map(id -> "set:" + id).toList());
    }

    @Transactional
    public int awardRoutine(Long userId, Long routineId) {
        return award(userId, ROUTINE_COMPLETE, "routine:" + routineId, ROUTINE_REWARD, DAILY_CAP);
    }

    private int award(Long userId, String reason, String dedupeKey, int amount, int reasonCap) {
        UserWallet wallet = lockWallet(userId);
        if (ledgerRepository.existsByUserIdAndReasonAndDedupeKey(userId, reason, dedupeKey)) return 0;
        LocalDateTime dayStart = LocalDate.now().atStartOfDay();
        int earnedToday = ledgerRepository.earnedSince(userId, dayStart, null);
        int earnedReason = ledgerRepository.earnedSince(userId, dayStart, reason);
        int grant = Math.min(amount, Math.min(DAILY_CAP - earnedToday, reasonCap - earnedReason));
        if (grant <= 0) return 0;
        wallet.add(grant);
        ledgerRepository.save(new GemLedger(userId, grant, wallet.getBalance(), reason, dedupeKey, LocalDateTime.now()));
        return grant;
    }

    @Transactional
    public void spend(Long userId, UserWallet wallet, int amount, String reason, String dedupeKey) {
        wallet.add(-amount);
        ledgerRepository.save(new GemLedger(userId, -amount, wallet.getBalance(), reason, dedupeKey, LocalDateTime.now()));
    }
}
