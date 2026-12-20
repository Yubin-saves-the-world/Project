package com.asdf.board.be;

import com.asdf.board.be.body.entity.BodyAnalysis;
import com.asdf.board.be.body.entity.Photo;
import com.asdf.board.be.body.repository.BodyAnalysisRepository;
import com.asdf.board.be.body.repository.PhotoRepository;
import com.asdf.board.be.global.security.TokenService;
import com.asdf.board.be.support.TestMailConfig;
import com.asdf.board.be.user.entity.User;
import com.asdf.board.be.user.repository.UserRepository;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestMailConfig.class)
@Transactional
@EnabledIfEnvironmentVariable(named = "DB_URL", matches = ".+")
class CorrectionProgramApiTest {

    private static final String REAL_AI_JUDGEMENTS =
            "[{\"item\":\"shoulder_tilt_deg\",\"level\":\"unavailable\",\"reason\":\"PROFILE_NOT_VALIDATED\"}]";

    @Autowired MockMvc mvc;
    @Autowired UserRepository userRepository;
    @Autowired PasswordEncoder passwordEncoder;
    @Autowired TokenService tokenService;
    @Autowired PhotoRepository photoRepository;
    @Autowired BodyAnalysisRepository analysisRepository;

    private User user;
    private String auth;

    @BeforeEach
    void setUp() throws Exception {
        String key = UUID.randomUUID().toString().substring(0, 8);
        user = userRepository.save(User.builder()
                .email(key + "@vitality.dev")
                .passwordHash(passwordEncoder.encode("test1234"))
                .nickname("c" + key)
                .role(User.Role.user)
                .build());
        auth = "Bearer " + tokenService.issue(user).value();
        mvc.perform(post("/api/users/me/profile").header("Authorization", auth)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"height_cm\":175.0,\"weight_kg\":73.5,\"age\":18,\"gender\":\"male\","
                                + "\"goal_type\":\"posture\",\"weekly_frequency\":3,\"experience_level\":\"under1y\"}"))
                .andExpect(status().isCreated());
    }

    private void analysis(String shoulder, String pelvis) {
        Photo photo = photoRepository.save(Photo.builder().user(user).type(Photo.Type.current)
                .storageKey("photos/" + user.getId() + "/" + UUID.randomUUID() + ".jpg")
                .contentType("image/jpeg").sizeBytes(1000).build());
        analysisRepository.saveAndFlush(BodyAnalysis.builder().user(user).photo(photo)
                .status(BodyAnalysis.Status.done).completedAt(LocalDateTime.now())
                .shoulderTiltDeg(new BigDecimal(shoulder)).pelvisTiltDeg(new BigDecimal(pelvis))
                .judgementsJson(REAL_AI_JUDGEMENTS).build());
    }

    @Test
    void 분석이_없으면_진단은_비고_항목별_기본_스트레칭을_준다() throws Exception {
        mvc.perform(get("/api/correction-exercises").header("Authorization", auth))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.analysis_id").doesNotExist())
                .andExpect(jsonPath("$.diagnosis", hasSize(0)))
                .andExpect(jsonPath("$.items", hasSize(0)))
                .andExpect(jsonPath("$.today", hasSize(3)))
                .andExpect(jsonPath("$.today[0].target_issue").value("shoulder_tilt"))
                .andExpect(jsonPath("$.today[1].target_issue").value("pelvis_tilt"))
                .andExpect(jsonPath("$.today[2].target_issue").value("neck_forward"))
                .andExpect(jsonPath("$.week_done_days").value(0));
    }

    @Test
    void 실제_AI_판정이_판정불가여도_각도로_진단하고_추천한다() throws Exception {
        analysis("4.0", "1.0");
        analysis("-3.1", "5.5");
        mvc.perform(get("/api/correction-exercises").header("Authorization", auth))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.diagnosis", hasSize(2)))
                .andExpect(jsonPath("$.diagnosis[0].issue").value("shoulder_tilt"))
                .andExpect(jsonPath("$.diagnosis[0].value_deg").value(-3.1))
                .andExpect(jsonPath("$.diagnosis[0].previous_deg").value(4.0))
                .andExpect(jsonPath("$.diagnosis[0].level").value("caution"))
                .andExpect(jsonPath("$.diagnosis[1].level").value("high"))
                .andExpect(jsonPath("$.items", hasSize(6)))
                .andExpect(jsonPath("$.items[0].target_issue").value("pelvis_tilt"))
                .andExpect(jsonPath("$.today", hasSize(3)))
                .andExpect(jsonPath("$.today[0].name").value("글루트 브릿지"))
                .andExpect(jsonPath("$.today[1].name").value("벽 천사"))
                .andExpect(jsonPath("$.today[2].name").value("고양이-낙타 자세"))
                .andExpect(jsonPath("$.today_minutes").value(9));
    }

    @Test
    void 상세는_단계와_주의사항과_타이머를_준다() throws Exception {
        String body = mvc.perform(get("/api/correction-exercises").header("Authorization", auth)
                        .param("target_issue", "neck_forward"))
                .andReturn().getResponse().getContentAsString();
        long id = Long.parseLong(body.replaceAll("(?s).*?\"items\":\\[\\{\"correction_id\":(\\d+).*", "$1"));
        mvc.perform(get("/api/correction-exercises/" + id).header("Authorization", auth))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("턱 당기기"))
                .andExpect(jsonPath("$.steps", hasSize(3)))
                .andExpect(jsonPath("$.hold_seconds").value(5))
                .andExpect(jsonPath("$.caution").isNotEmpty())
                .andExpect(jsonPath("$.done_today").value(false));
    }

    @Test
    void 완료는_하루_한_번만_남고_취소할_수_있다() throws Exception {
        String body = mvc.perform(get("/api/correction-exercises").header("Authorization", auth))
                .andReturn().getResponse().getContentAsString();
        long id = Long.parseLong(body.replaceAll("(?s).*?\"today\":\\[\\{\"correction_id\":(\\d+).*", "$1"));
        for (int i = 0; i < 2; i++) {
            mvc.perform(put("/api/correction-exercises/" + id + "/done").header("Authorization", auth))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.done_today").value(true))
                    .andExpect(jsonPath("$.week_done_days").value(1));
        }
        mvc.perform(get("/api/correction-exercises").header("Authorization", auth))
                .andExpect(jsonPath("$.today[0].done_today").value(true))
                .andExpect(jsonPath("$.today[1].done_today").value(false))
                .andExpect(jsonPath("$.week_done_days").value(1));
        mvc.perform(delete("/api/correction-exercises/" + id + "/done").header("Authorization", auth))
                .andExpect(jsonPath("$.done_today").value(false))
                .andExpect(jsonPath("$.week_done_days").value(0));
        mvc.perform(put("/api/correction-exercises/999999/done").header("Authorization", auth))
                .andExpect(status().isNotFound());
    }
}
