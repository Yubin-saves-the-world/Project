package com.asdf.board.be;

import com.asdf.board.be.global.security.TokenService;
import com.asdf.board.be.partner.service.GemService;
import com.asdf.board.be.support.TestMailConfig;
import com.asdf.board.be.user.entity.User;
import com.asdf.board.be.user.repository.UserRepository;
import com.asdf.board.be.workout.entity.WorkoutLog;
import com.asdf.board.be.workout.repository.ExerciseRepository;
import com.asdf.board.be.workout.repository.WorkoutLogRepository;
import java.time.LocalDate;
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

import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestMailConfig.class)
@Transactional
@EnabledIfEnvironmentVariable(named = "DB_URL", matches = ".+")
class StreakFreezeTest {

    @Autowired MockMvc mvc;
    @Autowired UserRepository userRepository;
    @Autowired PasswordEncoder passwordEncoder;
    @Autowired TokenService tokenService;
    @Autowired GemService gemService;
    @Autowired ExerciseRepository exerciseRepository;
    @Autowired WorkoutLogRepository workoutLogRepository;

    private User user;
    private String auth;

    @BeforeEach
    void setUp() {
        user = userRepository.save(User.builder()
                .email("freeze@vitality.dev")
                .passwordHash(passwordEncoder.encode("test1234"))
                .nickname("FreezeUser")
                .role(User.Role.user)
                .build());
        auth = "Bearer " + tokenService.issue(user).value();
    }

    private void fund(int amount) {
        gemService.lockWallet(user.getId()).add(amount);
    }

    private void worked(LocalDate day) {
        WorkoutLog log = WorkoutLog.builder().user(user).exercise(exerciseRepository.findAll().get(0))
                .workoutDate(day).startedAt(day.atTime(18, 0)).build();
        log.setStatus(WorkoutLog.Status.completed);
        workoutLogRepository.save(log);
    }

    private void buy(String key, int expected) throws Exception {
        mvc.perform(post("/api/shop/streak-freeze").header("Authorization", auth).header("Idempotency-Key", key))
                .andExpect(status().is(expected));
    }

    @Test
    void 보호권은_120무빗이고_같은_요청은_한_번만_결제된다() throws Exception {
        fund(300);
        buy("k1", 201);
        buy("k1", 201);
        mvc.perform(get("/api/shop/streak-freeze").header("Authorization", auth))
                .andExpect(jsonPath("$.owned").value(1))
                .andExpect(jsonPath("$.balance").value(180))
                .andExpect(jsonPath("$.price").value(120));
    }

    @Test
    void 최대_2개까지만_가질_수_있다() throws Exception {
        fund(500);
        buy("a", 201);
        buy("b", 201);
        buy("c", 409);
        mvc.perform(get("/api/shop/streak-freeze").header("Authorization", auth))
                .andExpect(jsonPath("$.owned").value(2))
                .andExpect(jsonPath("$.balance").value(260));
    }

    @Test
    void 무빗이_부족하면_살_수_없다() throws Exception {
        fund(119);
        buy("x", 409);
        mvc.perform(get("/api/shop/streak-freeze").header("Authorization", auth))
                .andExpect(jsonPath("$.owned").value(0))
                .andExpect(jsonPath("$.balance").value(119));
    }

    @Test
    void 어제_빠졌고_그제까지_이어졌다면_직접_쓰면_하루만_막아_준다() throws Exception {
        fund(120);
        buy("k", 201);
        worked(LocalDate.now().minusDays(2));
        String yesterday = LocalDate.now().minusDays(1).toString();

        mvc.perform(get("/api/me/streak-freeze").header("Authorization", auth))
                .andExpect(jsonPath("$.owned").value(1))
                .andExpect(jsonPath("$.protected_dates", hasSize(0)));

        mvc.perform(post("/api/me/streak-freeze/use").header("Authorization", auth))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.applied_date").value(yesterday))
                .andExpect(jsonPath("$.owned").value(0))
                .andExpect(jsonPath("$.protected_dates", hasItem(yesterday)));

        mvc.perform(post("/api/me/streak-freeze/use").header("Authorization", auth))
                .andExpect(status().isConflict());
    }

    @Test
    void 사지_않은_보호권은_저절로_쓰이지_않는다() throws Exception {
        fund(120);
        buy("k", 201);
        worked(LocalDate.now().minusDays(2));
        mvc.perform(get("/api/me/streak-freeze").header("Authorization", auth))
                .andExpect(jsonPath("$.owned").value(1));
        mvc.perform(get("/api/me/streak-freeze").header("Authorization", auth))
                .andExpect(jsonPath("$.owned").value(1))
                .andExpect(jsonPath("$.protected_dates", hasSize(0)));
    }

    @Test
    void 어제_운동했다면_쓸_수_없고_보호권은_그대로다() throws Exception {
        fund(240);
        buy("a", 201);
        buy("b", 201);
        worked(LocalDate.now().minusDays(1));
        mvc.perform(post("/api/me/streak-freeze/use").header("Authorization", auth))
                .andExpect(status().isConflict());
        mvc.perform(get("/api/me/streak-freeze").header("Authorization", auth))
                .andExpect(jsonPath("$.owned").value(2));
    }

    @Test
    void 이미_끊긴_뒤라면_쓸_수_없다() throws Exception {
        fund(120);
        buy("a", 201);
        worked(LocalDate.now().minusDays(5));
        mvc.perform(post("/api/me/streak-freeze/use").header("Authorization", auth))
                .andExpect(status().isConflict());
    }

    @Test
    void 보호권이_없으면_쓸_수_없다() throws Exception {
        worked(LocalDate.now().minusDays(2));
        mvc.perform(post("/api/me/streak-freeze/use").header("Authorization", auth))
                .andExpect(status().isConflict());
    }
}
