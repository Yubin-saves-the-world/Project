package com.asdf.board.be;

import com.asdf.board.be.body.service.AiAnalysisClient;
import com.asdf.board.be.global.security.TokenService;
import com.asdf.board.be.support.TestMailConfig;
import com.asdf.board.be.user.entity.User;
import com.asdf.board.be.user.repository.UserRepository;
import com.jayway.jsonpath.JsonPath;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.transaction.annotation.Transactional;

import java.util.Map;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestMailConfig.class)
@Transactional
@EnabledIfEnvironmentVariable(named = "DB_URL", matches = ".+")
class AnalysisAccessTest {

    @Autowired MockMvc mvc;
    @Autowired UserRepository userRepository;
    @Autowired TokenService tokenService;
    @MockitoBean AiAnalysisClient aiClient;

    private String mine;
    private String other;

    @BeforeEach
    void setUp() throws Exception {
        mine = signUp("mine@vitality.dev", "AccessMine");
        other = signUp("other@vitality.dev", "AccessOther");
        when(aiClient.isConfigured()).thenReturn(true);
        when(aiClient.analyze(any(), any())).thenReturn(Map.of());
    }

    @Test
    void 남의_측면_사진으로는_분석할_수_없다() throws Exception {
        long front = photo(mine, "front");
        long side = photo(other, "side");

        analyze(mine, "{\"photo_id\":" + front + ",\"side_photo_id\":" + side + "}")
                .andExpect(status().isForbidden());

        verify(aiClient, never()).analyze(any(), any());
    }

    @Test
    void 남의_목표_체형으로는_분석할_수_없다() throws Exception {
        long front = photo(mine, "front");
        long goal = goal(other);

        analyze(mine, "{\"photo_id\":" + front + ",\"goal_body_id\":" + goal + "}")
                .andExpect(status().isForbidden());
        memo(mine, "{\"text\":\"shoulder\",\"goal_body_id\":" + goal + "}")
                .andExpect(status().isForbidden());

        verify(aiClient, never()).similarity(any(), any());
    }

    @Test
    void 없는_측면_사진과_목표는_찾을_수_없다고_알린다() throws Exception {
        long front = photo(mine, "front");

        analyze(mine, "{\"photo_id\":" + front + ",\"side_photo_id\":99999999}").andExpect(status().isNotFound());
        analyze(mine, "{\"photo_id\":" + front + ",\"goal_body_id\":99999999}").andExpect(status().isNotFound());
    }

    @Test
    void 내_사진과_내_목표로는_분석할_수_있다() throws Exception {
        long front = photo(mine, "front");
        long side = photo(mine, "side");

        analyze(mine, "{\"photo_id\":" + front + ",\"side_photo_id\":" + side + ",\"goal_body_id\":" + goal(mine) + "}")
                .andExpect(status().isCreated());
    }

    @Test
    void 하루_3회를_넘으면_사진과_메모_모두_막는다() throws Exception {
        long front = photo(mine, "front");
        for (int i = 0; i < 2; i++) analyze(mine, "{\"photo_id\":" + front + "}").andExpect(status().isCreated());
        memo(mine, "{\"text\":\"shoulder\"}").andExpect(status().isCreated());

        analyze(mine, "{\"photo_id\":" + front + "}")
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("ANALYSIS_QUOTA_EXCEEDED"));
        memo(mine, "{\"text\":\"shoulder\"}").andExpect(status().isTooManyRequests());

        mvc.perform(get("/api/body-analyses/usage").header("Authorization", bearer(mine)))
                .andExpect(jsonPath("$.used").value(3));
        memo(other, "{\"text\":\"shoulder\"}").andExpect(status().isCreated());
    }

    @Test
    void 분석이_끝나기_전에는_같은_사용자의_분석을_또_시작할_수_없다() throws Exception {
        long front = photo(mine, "front");
        when(aiClient.analyze(any(), any())).thenAnswer(call -> {
            analyze(mine, "{\"photo_id\":" + front + "}")
                    .andExpect(status().isConflict())
                    .andExpect(jsonPath("$.code").value("ANALYSIS_IN_PROGRESS"));
            return Map.of();
        });

        analyze(mine, "{\"photo_id\":" + front + "}").andExpect(status().isCreated());
        memo(mine, "{\"text\":\"shoulder\"}").andExpect(status().isCreated());
    }

    @Test
    void 메모는_쓴_글을_그대로_돌려주고_500자를_넘으면_거절한다() throws Exception {
        String text = "a".repeat(500);
        String created = memo(mine, "{\"text\":\"  " + text + "  \"}").andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        long id = JsonPath.parse(created).read("$.analysis_id", Long.class);

        mvc.perform(get("/api/body-analyses/" + id).header("Authorization", bearer(mine)))
                .andExpect(jsonPath("$.source").value("text"))
                .andExpect(jsonPath("$.text_summary").value(text));
        mvc.perform(get("/api/body-analyses").header("Authorization", bearer(mine)))
                .andExpect(jsonPath("$.items[0].source").value("text"));
        memo(mine, "{\"text\":\"" + text + "a\"}").andExpect(status().isBadRequest());
    }

    private String signUp(String email, String nickname) {
        User user = User.builder().email(email).passwordHash("x").nickname(nickname).role(User.Role.user).build();
        return tokenService.issue(userRepository.save(user)).value();
    }

    private String bearer(String token) {
        return "Bearer " + token;
    }

    private long photo(String token, String side) throws Exception {
        MockMultipartFile image = new MockMultipartFile("image", side + ".jpg", "image/jpeg",
                new byte[]{(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, (byte) 0xE0, 0, 1, 2, 3});
        String res = mvc.perform(multipart("/api/photos").file(image).param("type", "current").param("side", side)
                        .header("Authorization", bearer(token)))
                .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
        return JsonPath.parse(res).read("$.photo_id", Long.class);
    }

    private long goal(String token) throws Exception {
        String res = mvc.perform(post("/api/goal-bodies").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"description\":\"goal\",\"photo_id\":" + photo(token, "front") + "}")
                        .header("Authorization", bearer(token)))
                .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
        return JsonPath.parse(res).read("$.goal_body_id", Long.class);
    }

    private ResultActions analyze(String token, String body) throws Exception {
        return mvc.perform(post("/api/body-analyses/photo").contentType(MediaType.APPLICATION_JSON)
                .content(body).header("Authorization", bearer(token)));
    }

    private ResultActions memo(String token, String body) throws Exception {
        return mvc.perform(post("/api/body-analyses/text").contentType(MediaType.APPLICATION_JSON)
                .content(body).header("Authorization", bearer(token)));
    }
}
