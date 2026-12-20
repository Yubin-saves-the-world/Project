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
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestMailConfig.class)
@Transactional
@EnabledIfEnvironmentVariable(named = "DB_URL", matches = ".+")
class NotificationSettingsApiTest {

    @Autowired MockMvc mvc;
    @Autowired UserRepository userRepository;
    @Autowired PasswordEncoder passwordEncoder;
    @Autowired TokenService tokenService;

    private String auth;

    @BeforeEach
    void setUp() {
        User user = userRepository.save(User.builder()
                .email("notify@vitality.dev")
                .passwordHash(passwordEncoder.encode("test1234"))
                .nickname("NotifyUser")
                .role(User.Role.user)
                .build());
        auth = "Bearer " + tokenService.issue(user).value();
    }

    @Test
    void 처음에는_모든_종류가_켜진_기본값으로_온다() throws Exception {
        mvc.perform(get("/api/notifications/settings").header("Authorization", auth))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items", hasSize(3)))
                .andExpect(jsonPath("$.items[0].type").value("workout"))
                .andExpect(jsonPath("$.items[0].enabled").value(true))
                .andExpect(jsonPath("$.items[0].notify_time").doesNotExist());
    }

    @Test
    void 하나만_바꿔도_나머지_종류는_기본값으로_남는다() throws Exception {
        mvc.perform(put("/api/notifications/settings/workout").header("Authorization", auth)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"enabled\":true,\"notify_time\":\"07:30\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.notify_time").value("07:30"));
        mvc.perform(put("/api/notifications/settings/streak_risk").header("Authorization", auth)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"enabled\":false}"))
                .andExpect(status().isOk());

        mvc.perform(get("/api/notifications/settings").header("Authorization", auth))
                .andExpect(jsonPath("$.items", hasSize(3)))
                .andExpect(jsonPath("$.items[0].notify_time").value("07:30"))
                .andExpect(jsonPath("$.items[1].type").value("diet"))
                .andExpect(jsonPath("$.items[1].enabled").value(true))
                .andExpect(jsonPath("$.items[2].type").value("streak_risk"))
                .andExpect(jsonPath("$.items[2].enabled").value(false));
    }
}
