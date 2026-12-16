package com.asdf.board.be.partner.service;

import com.asdf.board.be.global.exception.ApiException;
import com.asdf.board.be.global.exception.ErrorCode;
import com.asdf.board.be.partner.entity.Coupon;
import com.asdf.board.be.partner.entity.UserCoupon;
import com.asdf.board.be.partner.entity.UserWallet;
import com.asdf.board.be.partner.repository.CouponRepository;
import com.asdf.board.be.partner.repository.UserCouponRepository;
import com.asdf.board.be.user.entity.User;
import com.asdf.board.be.user.repository.UserRepository;
import java.security.SecureRandom;
import java.time.LocalDate;
import java.time.LocalDateTime;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class ShopService {

    private static final String CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    private static final SecureRandom RANDOM = new SecureRandom();

    private final GemService gemService;
    private final CouponRepository couponRepository;
    private final UserCouponRepository userCouponRepository;
    private final UserRepository userRepository;

    public record Redeemed(UserCoupon userCoupon, boolean replay) {}

    @Transactional
    public Redeemed redeem(Long userId, Long couponId, String requestKey) {
        if (requestKey == null || requestKey.isBlank() || requestKey.length() > 64) {
            throw new ApiException(ErrorCode.VALIDATION_FAILED);
        }
        UserWallet wallet = gemService.lockWallet(userId);

        var existing = userCouponRepository.findByUserIdAndRequestKey(userId, requestKey);
        if (existing.isPresent()) {
            if (!existing.get().getCoupon().getId().equals(couponId)) throw new ApiException(ErrorCode.VALIDATION_FAILED);
            return new Redeemed(existing.get(), true);
        }

        Coupon coupon = couponRepository.findById(couponId).orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
        LocalDate today = LocalDate.now();
        boolean onSale = coupon.isActive() && coupon.getGemCost() > 0
                && !coupon.getPartner().getContractStart().isAfter(today)
                && !coupon.getPartner().getContractEnd().isBefore(today);
        if (!onSale) throw new ApiException(ErrorCode.COUPON_UNAVAILABLE);
        if (wallet.getBalance() < coupon.getGemCost()) throw new ApiException(ErrorCode.INSUFFICIENT_GEMS);

        User user = userRepository.getReferenceById(userId);
        gemService.spend(userId, wallet, coupon.getGemCost(), GemService.SHOP_COUPON, "coupon:" + requestKey);
        UserCoupon issued = userCouponRepository.save(UserCoupon.builder()
                .user(user)
                .coupon(coupon)
                .validUntil(today.plusDays(coupon.getValidDays()))
                .code(newCode())
                .requestKey(requestKey)
                .gemSpent(coupon.getGemCost())
                .build());
        return new Redeemed(issued, false);
    }

    @Transactional
    public UserCoupon use(Long userId, Long userCouponId) {
        UserCoupon uc = userCouponRepository.findOwned(userCouponId, userId)
                .orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
        if (uc.getStatus() == UserCoupon.Status.used) throw new ApiException(ErrorCode.COUPON_ALREADY_USED);
        if (uc.getStatus() == UserCoupon.Status.expired || uc.getValidUntil().isBefore(LocalDate.now())) {
            uc.setStatus(UserCoupon.Status.expired);
            throw new ApiException(ErrorCode.COUPON_EXPIRED);
        }
        uc.setStatus(UserCoupon.Status.used);
        uc.setUsedAt(LocalDateTime.now());
        return uc;
    }

    private String newCode() {
        StringBuilder sb = new StringBuilder(12);
        for (int i = 0; i < 12; i++) sb.append(CODE_CHARS.charAt(RANDOM.nextInt(CODE_CHARS.length())));
        return sb.toString();
    }
}
