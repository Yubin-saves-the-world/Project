package com.asdf.board.be.partner.controller;

import com.asdf.board.be.global.time.KstTime;
import com.asdf.board.be.partner.entity.Coupon;
import com.asdf.board.be.partner.entity.GemLedger;
import com.asdf.board.be.partner.entity.UserCoupon;
import com.asdf.board.be.partner.repository.CouponRepository;
import com.asdf.board.be.partner.repository.GemLedgerRepository;
import com.asdf.board.be.partner.repository.UserCouponRepository;
import com.asdf.board.be.partner.service.GemService;
import com.asdf.board.be.partner.service.ShopService;
import com.asdf.board.be.partner.service.StreakFreezeService;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

@Tag(name = "shop", description = "상점")
@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class ShopController {

    private final CouponRepository couponRepository;
    private final UserCouponRepository userCouponRepository;
    private final GemLedgerRepository ledgerRepository;
    private final GemService gemService;
    private final ShopService shopService;
    private final StreakFreezeService freezeService;

    private Long userId(Jwt jwt) { return Long.valueOf(jwt.getSubject()); }

    @GetMapping("/me/wallet")
    @Transactional(readOnly = true)
    public Map<String, Object> wallet(@AuthenticationPrincipal Jwt jwt) {
        Long uid = userId(jwt);
        List<Map<String, Object>> history = ledgerRepository.findByUserIdOrderByIdDesc(uid, PageRequest.of(0, 30)).stream()
                .map(this::ledgerToMap).toList();
        return Map.of("balance", gemService.balance(uid), "history", history);
    }

    @GetMapping("/shop/coupons")
    @Transactional(readOnly = true)
    public Map<String, Object> shop(@AuthenticationPrincipal Jwt jwt) {
        List<Map<String, Object>> items = couponRepository.findOnSale(LocalDate.now()).stream()
                .map(this::couponToMap).toList();
        return Map.of("balance", gemService.balance(userId(jwt)), "items", items);
    }

    @PostMapping("/shop/coupons/{couponId}/redeem")
    public ResponseEntity<Map<String, Object>> redeem(
            @PathVariable Long couponId,
            @RequestHeader(name = "Idempotency-Key", required = false) String key,
            @AuthenticationPrincipal Jwt jwt) {
        Long uid = userId(jwt);
        ShopService.Redeemed r = shopService.redeem(uid, couponId, key);
        Map<String, Object> body = new LinkedHashMap<>(userCouponToMap(r.userCoupon()));
        body.put("balance", gemService.balance(uid));
        return ResponseEntity.status(r.replay() ? HttpStatus.OK : HttpStatus.CREATED).body(body);
    }

    @GetMapping("/me/coupons")
    @Transactional(readOnly = true)
    public Map<String, Object> myCoupons(@AuthenticationPrincipal Jwt jwt) {
        List<Map<String, Object>> items = userCouponRepository.findAllOfUser(userId(jwt)).stream()
                .map(this::userCouponToMap).toList();
        return Map.of("items", items);
    }

    @PostMapping("/me/coupons/{userCouponId}/use")
    public Map<String, Object> use(@PathVariable Long userCouponId, @AuthenticationPrincipal Jwt jwt) {
        return userCouponToMap(shopService.use(userId(jwt), userCouponId));
    }

    @GetMapping("/shop/streak-freeze")
    @Transactional(readOnly = true)
    public Map<String, Object> freezeShop(@AuthenticationPrincipal Jwt jwt) {
        Long uid = userId(jwt);
        return Map.of(
                "price", StreakFreezeService.PRICE,
                "max_held", StreakFreezeService.MAX_HELD,
                "owned", gemService.freezeCount(uid),
                "balance", gemService.balance(uid));
    }

    @PostMapping("/shop/streak-freeze")
    public ResponseEntity<Map<String, Object>> buyFreeze(
            @RequestHeader(name = "Idempotency-Key", required = false) String key,
            @AuthenticationPrincipal Jwt jwt) {
        Long uid = userId(jwt);
        freezeService.buy(uid, key);
        return ResponseEntity.status(HttpStatus.CREATED).body(Map.of(
                "owned", gemService.freezeCount(uid),
                "balance", gemService.balance(uid)));
    }

    @GetMapping("/me/streak-freeze")
    public Map<String, Object> freezeStatus(@AuthenticationPrincipal Jwt jwt) {
        return freezeToMap(freezeService.status(userId(jwt), LocalDate.now()));
    }

    @PostMapping("/me/streak-freeze/use")
    public Map<String, Object> freezeUse(@AuthenticationPrincipal Jwt jwt) {
        return freezeToMap(freezeService.use(userId(jwt), LocalDate.now()));
    }

    private Map<String, Object> freezeToMap(StreakFreezeService.Status s) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("owned", s.owned());
        m.put("protected_dates", s.protectedDates().stream().map(LocalDate::toString).toList());
        m.put("applied_date", s.appliedDate().map(LocalDate::toString).orElse(null));
        return m;
    }

    private Map<String, Object> couponToMap(Coupon c) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("coupon_id", c.getId());
        m.put("partner_name", c.getPartner().getName());
        m.put("title", c.getTitle());
        m.put("discount_desc", c.getDiscountDesc());
        m.put("valid_days", c.getValidDays());
        m.put("gem_cost", c.getGemCost());
        m.put("is_demo", c.isDemo());
        return m;
    }

    private Map<String, Object> userCouponToMap(UserCoupon uc) {
        boolean expired = uc.getStatus() == UserCoupon.Status.available && uc.getValidUntil().isBefore(LocalDate.now());
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("user_coupon_id", uc.getId());
        m.put("coupon_id", uc.getCoupon().getId());
        m.put("partner_name", uc.getCoupon().getPartner().getName());
        m.put("title", uc.getCoupon().getTitle());
        m.put("discount_desc", uc.getCoupon().getDiscountDesc());
        m.put("is_demo", uc.getCoupon().isDemo());
        m.put("status", expired ? UserCoupon.Status.expired.name() : uc.getStatus().name());
        m.put("code", uc.getCode());
        m.put("valid_until", uc.getValidUntil().toString());
        m.put("issued_at", KstTime.iso(uc.getIssuedAt()));
        m.put("used_at", KstTime.iso(uc.getUsedAt()));
        m.put("gem_spent", uc.getGemSpent());
        return m;
    }

    private Map<String, Object> ledgerToMap(GemLedger l) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("delta", l.getDelta());
        m.put("balance_after", l.getBalanceAfter());
        m.put("reason", l.getReason());
        m.put("created_at", KstTime.iso(l.getCreatedAt()));
        return m;
    }
}
