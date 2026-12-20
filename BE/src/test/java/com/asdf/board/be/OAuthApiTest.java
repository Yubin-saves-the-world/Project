package com.asdf.board.be;

import com.asdf.board.be.support.TestMailConfig;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@EnabledIfEnvironmentVariable(named = "DB_URL", matches = ".+")
class OAuthApiTest {

    @Nested
    @SpringBootTest(properties = "vitality.oauth.google.client-id=")
    @AutoConfigureMockMvc
    @Import(TestMailConfig.class)
    class WithoutGoogleSetup {
        @Autowired MockMvc mvc;

        @Test
        void googleLoginSaysTheMethodIsUnavailable() throws Exception {
            mvc.perform(post("/api/auth/oauth/google")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content("{\"id_token\":\"anything\"}"))
                    .andExpect(status().isServiceUnavailable())
                    .andExpect(jsonPath("$.code").value("SOCIAL_LOGIN_UNAVAILABLE"))
                    .andExpect(jsonPath("$.message").value("지금은 이 방법으로 로그인할 수 없어요. 이메일로 로그인해 주세요."));
        }
    }

    @Nested
    @SpringBootTest(properties = "vitality.oauth.google.client-id=test-web-client.apps.googleusercontent.com")
    @AutoConfigureMockMvc
    @Import(TestMailConfig.class)
    class WithGoogleSetup {
        @Autowired MockMvc mvc;

        @Test
        void brokenGoogleTokenGetsGoogleSpecificMessage() throws Exception {
            mvc.perform(post("/api/auth/oauth/google")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content("{\"id_token\":\"not-a-real-token\"}"))
                    .andExpect(status().isUnauthorized())
                    .andExpect(jsonPath("$.code").value("GOOGLE_LOGIN_FAILED"))
                    .andExpect(jsonPath("$.message").value("구글 계정을 확인하지 못했어요. 다시 시도해 주세요."));
        }

        @Test
        void missingGoogleTokenGetsGoogleSpecificMessage() throws Exception {
            mvc.perform(post("/api/auth/oauth/google")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content("{}"))
                    .andExpect(status().isUnauthorized())
                    .andExpect(jsonPath("$.code").value("GOOGLE_LOGIN_FAILED"));
        }

        @Test
        void missingKakaoTokenGetsKakaoSpecificMessage() throws Exception {
            mvc.perform(post("/api/auth/oauth/kakao")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content("{}"))
                    .andExpect(status().isUnauthorized())
                    .andExpect(jsonPath("$.code").value("KAKAO_LOGIN_FAILED"))
                    .andExpect(jsonPath("$.message").value("카카오 계정을 확인하지 못했어요. 다시 시도해 주세요."));
        }
    }
}
