package com.asdf.board.be;

import com.asdf.board.be.global.security.TokenService;
import com.asdf.board.be.support.TestMailConfig;
import com.asdf.board.be.user.entity.User;
import com.asdf.board.be.user.repository.UserRepository;
import com.asdf.board.be.workout.repository.ExerciseRepository;
import com.jayway.jsonpath.JsonPath;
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

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestMailConfig.class)
@Transactional
@EnabledIfEnvironmentVariable(named = "DB_URL", matches = ".+")
class WorkoutRewardTest {

    @Autowired MockMvc mvc;
    @Autowired UserRepository userRepository;
    @Autowired PasswordEncoder passwordEncoder;
    @Autowired TokenService tokenService;
    @Autowired ExerciseRepository exerciseRepository;

    private String auth;
    private Long exerciseId;

    @BeforeEach
    void setUp() {
        User user = userRepository.save(User.builder()
                .email("reward@vitality.dev")
                .passwordHash(passwordEncoder.encode("test1234"))
                .nickname("RewardUser")
                .role(User.Role.user)
                .build());
        auth = "Bearer " + tokenService.issue(user).value();
        exerciseId = exerciseRepository.findAll().get(0).getId();
    }

    private Long startLog() throws Exception {
        String res = mvc.perform(post("/api/workout-logs").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"exercise_id\":" + exerciseId + "}").header("Authorization", auth))
                .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
        return JsonPath.parse(res).read("$.log_id", Long.class);
    }

    private void addSet(Long logId, int weight) throws Exception {
        mvc.perform(post("/api/workout-logs/" + logId + "/sets").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"weight_kg\":" + weight + ",\"reps\":8}").header("Authorization", auth))
                .andExpect(status().isCreated());
    }

    @Test
    void 세트를_기록하면_완료_응답에_받은_무빗이_합산되어_온다() throws Exception {
        Long logId = startLog();
        addSet(logId, 40);
        addSet(logId, 40);
        addSet(logId, 40);
        mvc.perform(patch("/api/workout-logs/" + logId + "/complete").contentType(MediaType.APPLICATION_JSON)
                        .content("{}").header("Authorization", auth))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.gems_earned").value(6))
                .andExpect(jsonPath("$.personal_record").value(false));
    }

    @Test
    void 이전보다_무거운_중량이면_신기록으로_알려준다() throws Exception {
        Long first = startLog();
        addSet(first, 40);
        mvc.perform(patch("/api/workout-logs/" + first + "/complete").contentType(MediaType.APPLICATION_JSON)
                        .content("{}").header("Authorization", auth))
                .andExpect(jsonPath("$.personal_record").value(false));

        Long second = startLog();
        addSet(second, 45);
        mvc.perform(patch("/api/workout-logs/" + second + "/complete").contentType(MediaType.APPLICATION_JSON)
                        .content("{}").header("Authorization", auth))
                .andExpect(jsonPath("$.personal_record").value(true));
    }

    @Test
    void 같은_중량이면_신기록이_아니다() throws Exception {
        Long first = startLog();
        addSet(first, 40);
        mvc.perform(patch("/api/workout-logs/" + first + "/complete").contentType(MediaType.APPLICATION_JSON)
                        .content("{}").header("Authorization", auth)).andExpect(status().isOk());
        Long second = startLog();
        addSet(second, 40);
        mvc.perform(patch("/api/workout-logs/" + second + "/complete").contentType(MediaType.APPLICATION_JSON)
                        .content("{}").header("Authorization", auth))
                .andExpect(jsonPath("$.personal_record").value(false));
    }

    @Test
    void 하루_상한을_넘으면_받은_무빗이_줄어든다() throws Exception {
        Long logId = startLog();
        for (int i = 0; i < 25; i++) addSet(logId, 10);
        mvc.perform(patch("/api/workout-logs/" + logId + "/complete").contentType(MediaType.APPLICATION_JSON)
                        .content("{}").header("Authorization", auth))
                .andExpect(jsonPath("$.gems_earned").value(40));
    }
}
