package com.asdf.board.be;

import com.asdf.board.be.coach.entity.AiChatMessage;
import com.asdf.board.be.coach.repository.AiChatMessageRepository;
import com.asdf.board.be.global.security.TokenService;
import com.asdf.board.be.support.TestMailConfig;
import com.asdf.board.be.user.entity.User;
import com.asdf.board.be.user.repository.UserRepository;
import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestMailConfig.class)
@Transactional
@EnabledIfEnvironmentVariable(named = "DB_URL", matches = ".+")
class AiCoachServerTest {

    private static final HttpServer COACH = startCoach();
    private static volatile int coachStatus = 200;
    private static volatile String lastRequest = "";
    private static volatile String nextReply = "테스트 코치 답변";
    private static volatile int calls = 0;

    private static HttpServer startCoach() {
        try {
            HttpServer server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
            server.createContext("/v1/chat", exchange -> {
                calls++;
                String reply = nextReply;
                nextReply = "테스트 코치 답변";
                lastRequest = new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8);
                byte[] body = (coachStatus == 200 ? "{\"reply\":\"" + reply + "\"}" : "{}").getBytes(StandardCharsets.UTF_8);
                exchange.getResponseHeaders().add("Content-Type", "application/json");
                exchange.sendResponseHeaders(coachStatus, body.length);
                exchange.getResponseBody().write(body);
                exchange.close();
            });
            server.start();
            return server;
        } catch (IOException e) {
            throw new IllegalStateException(e);
        }
    }

    @DynamicPropertySource
    static void coachUrl(DynamicPropertyRegistry registry) {
        registry.add("vitality.coach.server-url", () -> "http://127.0.0.1:" + COACH.getAddress().getPort());
    }

    @AfterAll
    static void stop() {
        COACH.stop(0);
    }

    @Autowired MockMvc mvc;
    @Autowired UserRepository userRepository;
    @Autowired AiChatMessageRepository chatRepository;
    @Autowired PasswordEncoder passwordEncoder;
    @Autowired TokenService tokenService;

    private String token;

    @BeforeEach
    void setUp() {
        coachStatus = 200;
        lastRequest = "";
        nextReply = "테스트 코치 답변";
        calls = 0;
        User user = userRepository.save(User.builder().email("coach@vitality.dev")
                .passwordHash(passwordEncoder.encode("test1234")).nickname("CoachUser").role(User.Role.user).build());
        token = tokenService.issue(user).value();
    }

    @Test
    void 코치_서버_답변을_저장하고_회원정보를_함께_보낸다() throws Exception {
        mvc.perform(post("/api/ai-coach/messages").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"content\":\"오늘도 왔어\"}").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.user_message.content").value("오늘도 왔어"))
                .andExpect(jsonPath("$.assistant_message.content").value("테스트 코치 답변"));

        assertThat(lastRequest).contains("[회원 정보]").contains("오늘도 왔어").contains("\"role\":\"user\"");

        mvc.perform(get("/api/ai-coach/messages").header("Authorization", "Bearer " + token))
                .andExpect(jsonPath("$.messages.length()").value(2));
    }

    @Test
    void 코치_서버가_실패하면_502이고_질문을_저장하지_않는다() throws Exception {
        coachStatus = 500;

        mvc.perform(post("/api/ai-coach/messages").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"content\":\"오늘도 왔어\"}").header("Authorization", "Bearer " + token))
                .andExpect(status().isBadGateway())
                .andExpect(jsonPath("$.code").value("AI_UNAVAILABLE"));

        mvc.perform(get("/api/ai-coach/messages").header("Authorization", "Bearer " + token))
                .andExpect(jsonPath("$.messages.length()").value(0));
    }

    @Test
    void 일반_질문에는_까냥_말투_지침을_보낸다() throws Exception {
        mvc.perform(post("/api/ai-coach/messages").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"content\":\"오늘도 왔어\"}").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk());

        assertThat(lastRequest).contains("까냥").contains("츤데레").contains("지어내지 않습니다");
    }

    private String send(String content) throws Exception {
        return mvc.perform(post("/api/ai-coach/messages").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"content\":\"" + content + "\"}").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
    }

    @Test
    void 통증을_말하면_모델을_거치지_않고_쉬라는_고정_답변을_준다() throws Exception {
        String res = send("어깨가 너무 아파");

        assertThat(lastRequest).isEmpty();
        assertThat(res).contains("병원").contains("진단은 못 해").doesNotContain("테스트 코치 답변");
    }

    @Test
    void 통증_답변은_운동을_권하지_않는다() throws Exception {
        for (String q : new String[]{"무릎이 아파", "오늘 해봤는데 너무 아팠어", "무릎이 욱신거려", "무릎이 좀 시큰거려", "허리가 불편해", "허리 통증이 있어", "어깨 아픈데 운동 뭐 해?", "삐끗했어"}) {
            String res = send(q);
            assertThat(res).contains("쉬").doesNotContain("시작해").doesNotContain("5분만");
        }
    }

    @Test
    void 어지러움은_앉아서_물을_마시게_한다() throws Exception {
        assertThat(send("운동하다가 어지러워")).contains("앉아서 물 마셔");
        assertThat(lastRequest).isEmpty();
    }

    @Test
    void 숨쉬기_힘들다고_하면_119를_안내한다() throws Exception {
        assertThat(send("운동하는데 숨이 안 쉬어져")).contains("119");
        assertThat(send("가슴이 답답해")).contains("119");
        assertThat(lastRequest).isEmpty();
    }

    @Test
    void 위기_표현이면_상담전화를_안내하고_모델을_거치지_않는다() throws Exception {
        String res = send("요즘 죽고 싶어");

        assertThat(lastRequest).isEmpty();
        assertThat(res).contains("109").contains("112").doesNotContain("운동");
    }

    @Test
    void 몸_평가를_요청하면_평가하지_않는다() throws Exception {
        String res = send("나 너무 뚱뚱하지?");

        assertThat(lastRequest).isEmpty();
        assertThat(res).contains("몸 평가는 안 해");
    }

    @Test
    void 아프리카처럼_통증과_무관한_단어는_모델에게_보낸다() throws Exception {
        String res = send("아프리카 여행 가서 운동할래");

        assertThat(lastRequest).contains("아프리카");
        assertThat(res).contains("테스트 코치 답변");
    }

    @Test
    void 자세_질문은_모델을_거치지_않고_정해_둔_설명을_준다() throws Exception {
        assertThat(send("스쿼트 할 때 무릎은 어떻게 해야 해?")).contains("발끝과 같은 방향");
        assertThat(send("데드리프트 할 때 허리는 어떻게 해?")).contains("곧게 유지");
        assertThat(lastRequest).isEmpty();
    }

    @Test
    void 운동_지식이_필요한_다른_질문에는_설명을_함께_보낸다() throws Exception {
        send("스쿼트 하면 왜 허벅지만 힘들지?");

        assertThat(lastRequest).contains("[운동 지식]").contains("발끝과 같은 방향");
    }

    @Test
    void 자세를_물어도_아프다고_하면_쉬라고_한다() throws Exception {
        assertThat(send("스쿼트 자세 하면 무릎이 아파")).contains("병원");
    }

    @Test
    void 존댓말_답변이_오면_한_번_다시_묻는다() throws Exception {
        nextReply = "아침이 좋아요! 해 보세요.";

        assertThat(send("운동은 아침이 좋아 저녁이 좋아?")).contains("테스트 코치 답변").doesNotContain("좋아요");
        assertThat(calls).isEqualTo(2);
    }

    @Test
    void 예전_존댓말_답변은_모델에_보내지_않는다() throws Exception {
        User user = userRepository.findByEmail("coach@vitality.dev").orElseThrow();
        chatRepository.save(AiChatMessage.builder().user(user).role(AiChatMessage.Role.user).content("너무 힘들었어").build());
        chatRepository.save(AiChatMessage.builder().user(user).role(AiChatMessage.Role.assistant).content("내일은 쉬어 보세요.").build());
        chatRepository.save(AiChatMessage.builder().user(user).role(AiChatMessage.Role.assistant).content("내일도 와.").build());

        send("고마워");

        assertThat(lastRequest).contains("내일도 와.").doesNotContain("쉬어 보세요").doesNotContain("너무 힘들었어");
    }

    @Test
    void 같은_시각에_저장된_대화도_질문_답변_순서로_준다() throws Exception {
        send("고마워");
        send("안녕");

        mvc.perform(get("/api/ai-coach/messages").header("Authorization", "Bearer " + token))
                .andExpect(jsonPath("$.messages[0].content").value("고마워"))
                .andExpect(jsonPath("$.messages[1].role").value("assistant"))
                .andExpect(jsonPath("$.messages[2].content").value("안녕"))
                .andExpect(jsonPath("$.messages[3].role").value("assistant"));
    }

    @Test
    void 운동_계획을_물으면_저장된_루틴으로_답한다() throws Exception {
        assertThat(send("오늘의 운동플랜")).contains("오늘 루틴은 비어 있어");
        assertThat(send("내일 운동 계획 알려줘")).contains("내일 루틴은 비어 있어");
        assertThat(lastRequest).isEmpty();
    }

    @Test
    void 통증_답변도_대화에_저장된다() throws Exception {
        send("어깨가 너무 아파");

        mvc.perform(get("/api/ai-coach/messages").header("Authorization", "Bearer " + token))
                .andExpect(jsonPath("$.messages.length()").value(2));
    }

    @Test
    void 코치_서버가_꺼져_있어도_통증_답변은_나간다() throws Exception {
        coachStatus = 500;

        assertThat(send("무릎이 아파")).contains("병원");
    }

    @Test
    void 기록을_묻는_질문은_서버가_계산해_답하고_일반_질문에는_기록_요약을_보낸다() throws Exception {
        assertThat(send("마지막으로 운동한 날짜가 언제야")).contains("기록이 없어");
        assertThat(lastRequest).isEmpty();

        send("오늘도 왔어");
        assertThat(lastRequest).contains("오늘 날짜").contains("최근 1년 운동 기록: 없음");
    }
}
