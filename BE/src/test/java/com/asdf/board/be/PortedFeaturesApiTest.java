package com.asdf.board.be;

import com.asdf.board.be.global.security.TokenService;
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
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.UUID;

import static org.hamcrest.Matchers.greaterThan;
import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest(properties = "vitality.upload.dir=${java.io.tmpdir}/movid-test-uploads")
@AutoConfigureMockMvc
@Import(TestMailConfig.class)
@Transactional
@EnabledIfEnvironmentVariable(named = "DB_URL", matches = ".+")
class PortedFeaturesApiTest {

    @Autowired MockMvc mvc;
    @Autowired UserRepository userRepository;
    @Autowired PasswordEncoder passwordEncoder;
    @Autowired TokenService tokenService;

    private String userToken;
    private String adminToken;

    @BeforeEach
    void setUp() throws Exception {
        userToken = "Bearer " + tokenService.issue(save(User.Role.user)).value();
        adminToken = "Bearer " + tokenService.issue(save(User.Role.admin)).value();
        mvc.perform(post("/api/users/me/profile").header("Authorization", userToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"height_cm\":175.0,\"weight_kg\":73.5,\"age\":18,\"gender\":\"male\","
                                + "\"goal_type\":\"muscle\",\"weekly_frequency\":5,\"experience_level\":\"over1y\"}"))
                .andExpect(status().isCreated());
    }

    @Test
    void 신체정보가_없으면_온보딩을_요구한다() throws Exception {
        String fresh = "Bearer " + tokenService.issue(save(User.Role.user)).value();
        mvc.perform(get("/api/correction-exercises").header("Authorization", fresh))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("ONBOARDING_REQUIRED"));
    }

    private User save(User.Role role) {
        String key = UUID.randomUUID().toString().substring(0, 8);
        return userRepository.save(User.builder()
                .email(key + "@vitality.dev")
                .passwordHash(passwordEncoder.encode("test1234"))
                .nickname("p" + key)
                .role(role)
                .build());
    }

    @Test
    void 알레르기를_등록_조회_중복거절_삭제한다() throws Exception {
        String body = "{\"item\":\"땅콩\"}";
        String created = mvc.perform(post("/api/users/me/allergies").header("Authorization", userToken)
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        mvc.perform(post("/api/users/me/allergies").header("Authorization", userToken)
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("ALLERGY_DUPLICATED"));
        mvc.perform(get("/api/users/me/allergies").header("Authorization", userToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items", hasSize(1)));
        String id = created.replaceAll(".*\"allergy_id\":(\\d+).*", "$1");
        mvc.perform(delete("/api/users/me/allergies/" + id).header("Authorization", userToken))
                .andExpect(status().isNoContent());
    }

    @Test
    void 교정운동_시드를_조회한다() throws Exception {
        mvc.perform(get("/api/correction-exercises").header("Authorization", userToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items", hasSize(0)));
        mvc.perform(get("/api/correction-exercises").header("Authorization", userToken)
                        .param("target_issue", "shoulder_tilt"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items.length()").value(greaterThan(0)));
    }

    @Test
    void 연속운동일과_통계는_기록이_없어도_응답한다() throws Exception {
        mvc.perform(get("/api/streaks").header("Authorization", userToken))
                .andExpect(status().isOk());
        LocalDate today = LocalDate.now();
        mvc.perform(get("/api/workout-logs/stats").header("Authorization", userToken)
                        .param("start_date", today.minusDays(6).toString())
                        .param("end_date", today.toString()))
                .andExpect(status().isOk());
    }

    @Test
    void 식단은_분석_없이는_만들_수_없다() throws Exception {
        mvc.perform(get("/api/diet-plans").header("Authorization", userToken))
                .andExpect(status().is4xxClientError());
        mvc.perform(post("/api/diet-plans").header("Authorization", userToken)
                        .contentType(MediaType.APPLICATION_JSON).content("{\"analysis_id\":999999}"))
                .andExpect(status().is4xxClientError());
    }

    @Test
    void 제휴상품과_쿠폰함을_조회한다() throws Exception {
        mvc.perform(get("/api/partner-products").header("Authorization", userToken))
                .andExpect(status().isOk());
        mvc.perform(get("/api/user-coupons").header("Authorization", userToken))
                .andExpect(status().isOk());
    }

    private long upload(String type) throws Exception {
        MockMultipartFile image = new MockMultipartFile("image", "a.jpg", "image/jpeg",
                new byte[] {(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, (byte) 0xE0, 0, 0, 0, 0});
        String res = mvc.perform(multipart("/api/photos").file(image)
                        .file(new MockMultipartFile("type", "", "text/plain", type.getBytes()))
                        .header("Authorization", userToken))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return Long.parseLong(res.replaceAll(".*\"photo_id\":(\\d+).*", "$1"));
    }

    @Test
    void 사진을_한장_또는_종류별로_삭제한다() throws Exception {
        long one = upload("current");
        upload("current");
        upload("goal");
        mvc.perform(delete("/api/photos/" + one).header("Authorization", userToken))
                .andExpect(status().isNoContent());
        mvc.perform(get("/api/photos/" + one).header("Authorization", userToken))
                .andExpect(status().isNotFound());
        mvc.perform(delete("/api/photos").param("type", "current").header("Authorization", userToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.deleted_count").value(1))
                .andExpect(jsonPath("$.skipped_count").value(0));
        mvc.perform(get("/api/photos").header("Authorization", userToken))
                .andExpect(jsonPath("$.items", hasSize(1)));
    }

    @Test
    void 남의_사진은_지울_수_없다() throws Exception {
        long mine = upload("current");
        String other = "Bearer " + tokenService.issue(save(User.Role.user)).value();
        mvc.perform(delete("/api/photos/" + mine).header("Authorization", other))
                .andExpect(status().isNotFound());
    }

    @Test
    void 목표체형을_지우면_목표사진도_지워진다() throws Exception {
        long photo = upload("goal");
        String res = mvc.perform(post("/api/goal-bodies").header("Authorization", userToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"description\":\"어깨 넓게\",\"photo_id\":" + photo + "}"))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        String goalId = res.replaceAll(".*\"goal_body_id\":(\\d+).*", "$1");
        mvc.perform(delete("/api/goal-bodies/" + goalId).header("Authorization", userToken))
                .andExpect(status().isNoContent());
        mvc.perform(get("/api/goal-bodies").header("Authorization", userToken))
                .andExpect(status().isNotFound());
        mvc.perform(get("/api/photos/" + photo).header("Authorization", userToken))
                .andExpect(status().isNotFound());
    }

    @Test
    void 내_정보를_수정하고_동의를_철회한다() throws Exception {
        String nick = "n" + UUID.randomUUID().toString().substring(0, 8);
        mvc.perform(patch("/api/users/me").header("Authorization", userToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nickname\":\"" + nick + "\",\"body_photo_agreed\":false}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.nickname").value(nick))
                .andExpect(jsonPath("$.body_photo_agreed").value(false));
        mvc.perform(patch("/api/users/me").header("Authorization", userToken)
                        .contentType(MediaType.APPLICATION_JSON).content("{\"terms_agreed\":false}"))
                .andExpect(status().isBadRequest());
        mvc.perform(patch("/api/users/me").header("Authorization", userToken)
                        .contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void 신체정보_이력과_내_신고내역을_조회한다() throws Exception {
        mvc.perform(get("/api/users/me/profile/history").header("Authorization", userToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items", hasSize(1)))
                .andExpect(jsonPath("$.total").value(1));
        mvc.perform(get("/api/reports").header("Authorization", userToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items", hasSize(0)));
        mvc.perform(get("/api/reports").param("page_size", "51").header("Authorization", userToken))
                .andExpect(status().isBadRequest());
    }

    @Test
    void 관리자_API는_일반회원을_막고_관리자는_허용한다() throws Exception {
        mvc.perform(get("/api/admin/users").header("Authorization", userToken))
                .andExpect(status().isForbidden());
        String body = "{\"name\":\"테스트 제휴사\",\"contract_start\":\"2026-01-01\",\"contract_end\":\"2027-12-31\"}";
        mvc.perform(post("/api/admin/partners").header("Authorization", adminToken)
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isCreated());
        mvc.perform(get("/api/admin/partners").header("Authorization", adminToken))
                .andExpect(status().isOk());
        mvc.perform(get("/api/admin/users").header("Authorization", adminToken))
                .andExpect(status().isOk());
    }
}
