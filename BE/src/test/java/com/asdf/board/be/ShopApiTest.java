package com.asdf.board.be;

import com.asdf.board.be.global.security.TokenService;
import com.asdf.board.be.partner.entity.Coupon;
import com.asdf.board.be.partner.repository.CouponRepository;
import com.asdf.board.be.partner.service.GemService;
import com.asdf.board.be.support.TestMailConfig;
import com.asdf.board.be.user.entity.User;
import com.asdf.board.be.user.repository.UserRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import static org.hamcrest.Matchers.hasSize;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestMailConfig.class)
@Transactional
@EnabledIfEnvironmentVariable(named = "DB_URL", matches = ".+")
class ShopApiTest {

    @Autowired MockMvc mvc;
    @Autowired UserRepository userRepository;
    @Autowired PasswordEncoder passwordEncoder;
    @Autowired TokenService tokenService;
    @Autowired GemService gemService;
    @Autowired CouponRepository couponRepository;

    private User user;
    private String token;
    private Coupon cheap;

    @BeforeEach
    void setUp() {
        user = userRepository.save(User.builder()
                .email("shop@vitality.dev")
                .passwordHash(passwordEncoder.encode("test1234"))
                .nickname("ShopUser")
                .role(User.Role.user)
                .build());
        token = tokenService.issue(user).value();
        cheap = couponRepository.findOnSale(java.time.LocalDate.now()).get(0);
    }

    private void fund(int amount) {
        gemService.lockWallet(user.getId()).add(amount);
    }

    private String auth() { return "Bearer " + token; }

    @Test
    void 상점_목록은_시연용_표시와_가격을_준다() throws Exception {
        mvc.perform(get("/api/shop/coupons").header("Authorization", auth()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.balance").value(0))
                .andExpect(jsonPath("$.items[0].is_demo").value(true))
                .andExpect(jsonPath("$.items[0].gem_cost").value(cheap.getGemCost()));
    }

    @Test
    void 무빗이_부족하면_교환되지_않고_잔액도_그대로다() throws Exception {
        fund(cheap.getGemCost() - 1);
        mvc.perform(post("/api/shop/coupons/" + cheap.getId() + "/redeem")
                        .header("Authorization", auth()).header("Idempotency-Key", "k1"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("INSUFFICIENT_GEMS"));
        assertEquals(cheap.getGemCost() - 1, gemService.balance(user.getId()));
        mvc.perform(get("/api/me/coupons").header("Authorization", auth()))
                .andExpect(jsonPath("$.items", hasSize(0)));
    }

    @Test
    void 교환하면_무빗이_차감되고_쿠폰함에_들어온다() throws Exception {
        fund(cheap.getGemCost() + 10);
        mvc.perform(post("/api/shop/coupons/" + cheap.getId() + "/redeem")
                        .header("Authorization", auth()).header("Idempotency-Key", "k1"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.status").value("available"))
                .andExpect(jsonPath("$.balance").value(10))
                .andExpect(jsonPath("$.code").isNotEmpty());
        mvc.perform(get("/api/me/coupons").header("Authorization", auth()))
                .andExpect(jsonPath("$.items", hasSize(1)));
        mvc.perform(get("/api/me/wallet").header("Authorization", auth()))
                .andExpect(jsonPath("$.balance").value(10))
                .andExpect(jsonPath("$.history[0].delta").value(-cheap.getGemCost()))
                .andExpect(jsonPath("$.history[0].reason").value("shop_coupon"));
    }

    @Test
    void 같은_요청키로_다시_보내면_쿠폰도_차감도_한_번뿐이다() throws Exception {
        fund(cheap.getGemCost() * 3);
        String url = "/api/shop/coupons/" + cheap.getId() + "/redeem";
        mvc.perform(post(url).header("Authorization", auth()).header("Idempotency-Key", "same"))
                .andExpect(status().isCreated());
        mvc.perform(post(url).header("Authorization", auth()).header("Idempotency-Key", "same"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.balance").value(cheap.getGemCost() * 2));
        mvc.perform(get("/api/me/coupons").header("Authorization", auth()))
                .andExpect(jsonPath("$.items", hasSize(1)));
    }

    @Test
    void 요청키가_없으면_거절한다() throws Exception {
        fund(cheap.getGemCost());
        mvc.perform(post("/api/shop/coupons/" + cheap.getId() + "/redeem").header("Authorization", auth()))
                .andExpect(status().isBadRequest());
        assertEquals(cheap.getGemCost(), gemService.balance(user.getId()));
    }

    @Test
    void 판매하지_않는_쿠폰은_교환할_수_없다() throws Exception {
        fund(1000);
        cheap.setActive(false);
        couponRepository.saveAndFlush(cheap);
        mvc.perform(post("/api/shop/coupons/" + cheap.getId() + "/redeem")
                        .header("Authorization", auth()).header("Idempotency-Key", "k1"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("COUPON_UNAVAILABLE"));
        assertEquals(1000, gemService.balance(user.getId()));
    }

    @Test
    void 쿠폰은_한_번만_사용할_수_있다() throws Exception {
        fund(cheap.getGemCost());
        String body = mvc.perform(post("/api/shop/coupons/" + cheap.getId() + "/redeem")
                        .header("Authorization", auth()).header("Idempotency-Key", "k1"))
                .andReturn().getResponse().getContentAsString();
        Long id = com.jayway.jsonpath.JsonPath.parse(body).read("$.user_coupon_id", Long.class);
        mvc.perform(post("/api/me/coupons/" + id + "/use").header("Authorization", auth()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("used"));
        mvc.perform(post("/api/me/coupons/" + id + "/use").header("Authorization", auth()))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("COUPON_ALREADY_USED"));
    }

    @Test
    void 남의_쿠폰은_사용할_수_없다() throws Exception {
        fund(cheap.getGemCost());
        String body = mvc.perform(post("/api/shop/coupons/" + cheap.getId() + "/redeem")
                        .header("Authorization", auth()).header("Idempotency-Key", "k1"))
                .andReturn().getResponse().getContentAsString();
        Long id = com.jayway.jsonpath.JsonPath.parse(body).read("$.user_coupon_id", Long.class);
        User other = userRepository.save(User.builder()
                .email("other@vitality.dev")
                .passwordHash(passwordEncoder.encode("test1234"))
                .nickname("OtherUser")
                .role(User.Role.user)
                .build());
        mvc.perform(post("/api/me/coupons/" + id + "/use")
                        .header("Authorization", "Bearer " + tokenService.issue(other).value()))
                .andExpect(status().isNotFound());
    }

    @Test
    void 같은_세트는_한_번만_적립되고_세트_적립은_하루_40이_상한이다() {
        assertEquals(2, gemService.awardSet(user.getId(), 1L));
        assertEquals(0, gemService.awardSet(user.getId(), 1L));
        for (long id = 2; id <= 30; id++) gemService.awardSet(user.getId(), id);
        assertEquals(40, gemService.balance(user.getId()));
    }

    @Test
    void 하루_적립_총합은_80이_상한이다() {
        for (long id = 1; id <= 20; id++) gemService.awardSet(user.getId(), id);
        assertEquals(20, gemService.awardRoutine(user.getId(), 1L));
        assertEquals(20, gemService.awardRoutine(user.getId(), 2L));
        assertEquals(0, gemService.awardRoutine(user.getId(), 3L));
        assertEquals(80, gemService.balance(user.getId()));
    }
}
