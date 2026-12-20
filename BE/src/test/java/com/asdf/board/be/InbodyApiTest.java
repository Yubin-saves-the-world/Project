package com.asdf.board.be;

import com.asdf.board.be.body.entity.BodyAnalysis;
import com.asdf.board.be.body.entity.InbodyRecord;
import com.asdf.board.be.body.repository.BodyAnalysisRepository;
import com.asdf.board.be.body.repository.InbodyRecordRepository;
import com.asdf.board.be.diet.service.DietPlanner;
import com.asdf.board.be.global.enums.ExperienceLevel;
import com.asdf.board.be.global.security.TokenService;
import com.asdf.board.be.support.TestMailConfig;
import com.asdf.board.be.user.entity.User;
import com.asdf.board.be.user.entity.UserProfile;
import com.asdf.board.be.user.repository.UserProfileRepository;
import com.asdf.board.be.user.repository.UserRepository;
import com.asdf.board.be.workout.repository.RoutineItemRepository;
import com.asdf.board.be.workout.repository.RoutineRepository;
import java.math.BigDecimal;
import java.time.LocalDate;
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
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockMultipartHttpServletRequestBuilder;
import org.springframework.transaction.annotation.Transactional;

import static org.hamcrest.Matchers.hasSize;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest(properties = "vitality.inbody.dir=${java.io.tmpdir}/movid-test-inbody")
@AutoConfigureMockMvc
@Import(TestMailConfig.class)
@Transactional
@EnabledIfEnvironmentVariable(named = "DB_URL", matches = ".+")
class InbodyApiTest {

    private static final byte[] JPEG = {(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, (byte) 0xE0, 0, 16, 'J', 'F'};

    @Autowired MockMvc mvc;
    @Autowired UserRepository userRepository;
    @Autowired UserProfileRepository profileRepository;
    @Autowired BodyAnalysisRepository analysisRepository;
    @Autowired InbodyRecordRepository inbodyRepository;
    @Autowired RoutineRepository routineRepository;
    @Autowired RoutineItemRepository routineItemRepository;
    @Autowired DietPlanner planner;
    @Autowired PasswordEncoder passwordEncoder;
    @Autowired TokenService tokenService;

    private User user;
    private String token;

    @BeforeEach
    void setUp() {
        user = save();
        token = "Bearer " + tokenService.issue(user).value();
    }

    private User save() {
        String key = UUID.randomUUID().toString().substring(0, 8);
        User u = userRepository.save(User.builder().email(key + "@vitality.dev")
                .passwordHash(passwordEncoder.encode("test1234")).nickname("ib" + key).role(User.Role.user).build());
        profileRepository.save(UserProfile.builder().user(u).heightCm(new BigDecimal("177")).weightKg(new BigDecimal("73"))
                .age(18).gender(UserProfile.Gender.male).goalType(UserProfile.GoalType.muscle)
                .weeklyFrequency(1).experienceLevel(ExperienceLevel.under3m).build());
        return u;
    }

    private String create(String json) throws Exception {
        return mvc.perform(post("/api/inbody").header("Authorization", token)
                        .contentType(MediaType.APPLICATION_JSON).content(json))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString().replaceAll(".*\"inbody_id\":(\\d+).*", "$1");
    }

    private MockMultipartHttpServletRequestBuilder putPhoto(String id, byte[] bytes) {
        MockMultipartHttpServletRequestBuilder b = multipart("/api/inbody/" + id + "/photo");
        b.with(r -> {
            r.setMethod("PUT");
            return r;
        });
        b.file(new MockMultipartFile("image", "sheet.jpg", "image/jpeg", bytes));
        return b;
    }

    @Test
    void 저장하면_제지방량을_계산하고_최신순으로_보여_준다() throws Exception {
        create("{\"measured_on\":\"" + LocalDate.now().minusDays(10) + "\",\"weight_kg\":74.0,\"body_fat_kg\":15.0}");
        mvc.perform(post("/api/inbody").header("Authorization", token).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"weight_kg\":72.5,\"skeletal_muscle_kg\":33.1,\"body_fat_percent\":20.0,"
                                + "\"bmr_kcal\":1650,\"visceral_fat_level\":6,\"inbody_score\":78,\"source\":\"photo\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.lean_mass_kg").value(58.0))
                .andExpect(jsonPath("$.source").value("photo"))
                .andExpect(jsonPath("$.has_photo").value(false));
        mvc.perform(get("/api/inbody").header("Authorization", token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items", hasSize(2)))
                .andExpect(jsonPath("$.items[0].weight_kg").value(72.5))
                .andExpect(jsonPath("$.items[1].body_fat_percent").value(20.3));
    }

    @Test
    void 범위를_벗어나거나_미래_날짜면_거절한다() throws Exception {
        for (String body : new String[] {
                "{\"weight_kg\":10}",
                "{\"weight_kg\":70,\"body_fat_percent\":90}",
                "{\"weight_kg\":70,\"body_fat_kg\":75}",
                "{\"weight_kg\":70,\"measured_on\":\"" + LocalDate.now().plusDays(3) + "\"}",
                "{\"weight_kg\":70,\"source\":\"ocr\"}"}) {
            mvc.perform(post("/api/inbody").header("Authorization", token)
                            .contentType(MediaType.APPLICATION_JSON).content(body))
                    .andExpect(status().isBadRequest());
        }
    }

    @Test
    void 결과지_사진은_본인만_받고_삭제하면_함께_지워진다() throws Exception {
        String id = create("{\"weight_kg\":70}");
        mvc.perform(putPhoto(id, JPEG).header("Authorization", token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.has_photo").value(true));
        mvc.perform(get("/api/inbody/" + id + "/photo").header("Authorization", token))
                .andExpect(status().isOk())
                .andExpect(content().contentType("image/jpeg"))
                .andExpect(header().string("Cache-Control", org.hamcrest.Matchers.containsString("no-store")))
                .andExpect(content().bytes(JPEG));
        String other = "Bearer " + tokenService.issue(save()).value();
        mvc.perform(get("/api/inbody/" + id + "/photo").header("Authorization", other))
                .andExpect(status().isNotFound());
        mvc.perform(get("/api/inbody/" + id + "/photo"))
                .andExpect(status().isUnauthorized());
        mvc.perform(putPhoto(id, "not an image".getBytes()).header("Authorization", token))
                .andExpect(status().isBadRequest());
        mvc.perform(delete("/api/inbody/" + id).header("Authorization", token))
                .andExpect(status().isNoContent());
        mvc.perform(get("/api/inbody/" + id + "/photo").header("Authorization", token))
                .andExpect(status().isNotFound());
    }

    @Test
    void 분석_결과에_30일_안의_인바디를_함께_준다() throws Exception {
        create("{\"measured_on\":\"" + LocalDate.now().minusDays(40) + "\",\"weight_kg\":75}");
        create("{\"measured_on\":\"" + LocalDate.now().minusDays(5) + "\",\"weight_kg\":71.2,\"skeletal_muscle_kg\":32}");
        BodyAnalysis analysis = analysisRepository.save(BodyAnalysis.builder().user(user)
                .source(BodyAnalysis.Source.text).status(BodyAnalysis.Status.done)
                .textInput("t").textSummary("t").completedAt(LocalDateTime.now()).build());
        mvc.perform(get("/api/body-analyses/" + analysis.getId()).header("Authorization", token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.inbody.weight_kg").value(71.2))
                .andExpect(jsonPath("$.inbody.skeletal_muscle_kg").value(32));
    }

    @Test
    void 골격근_비율이_낮으면_추천_루틴을_근력_위주로_만든다() throws Exception {
        create("{\"weight_kg\":80,\"skeletal_muscle_kg\":28}");
        BodyAnalysis analysis = analysisRepository.save(BodyAnalysis.builder().user(user)
                .source(BodyAnalysis.Source.text).status(BodyAnalysis.Status.done)
                .shoulderTiltDeg(BigDecimal.ONE).pelvisTiltDeg(BigDecimal.ONE)
                .textInput("t").textSummary("t").completedAt(LocalDateTime.now()).build());
        mvc.perform(post("/api/routines").header("Authorization", token).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"analysis_id\":" + analysis.getId() + "}"))
                .andExpect(status().isCreated());
        var routine = routineRepository.findAll().stream()
                .filter(r -> r.getUser().getId().equals(user.getId())).findFirst().orElseThrow();
        var items = routineItemRepository.findByRoutineIdOrderByOrderNoAsc(routine.getId());
        assertTrue(items.stream().allMatch(i -> i.getTargetSets() == 4 && i.getTargetReps() == 8));
        assertTrue(items.get(0).getReason().contains("인바디"));
    }

    @Test
    void 식단_칼로리는_인바디_기초대사량과_제지방량을_쓴다() {
        UserProfile profile = profileRepository.findFirstByUserIdOrderByIdDesc(user.getId()).orElseThrow();
        InbodyRecord inbody = inbodyRepository.save(InbodyRecord.builder().user(user).measuredOn(LocalDate.now())
                .weightKg(new BigDecimal("73")).bodyFatKg(new BigDecimal("13")).bmrKcal(1700).build());
        DietPlanner.Macros withInbody = planner.macros(profile, inbody);
        assertEquals(Math.round(1700 * 1.375 * 1.10 / 10.0) * 10, withInbody.targetKcal());
        assertEquals(150, withInbody.proteinG());
        DietPlanner.Macros lean = planner.macros(profile, inbodyRepository.save(InbodyRecord.builder().user(user)
                .measuredOn(LocalDate.now()).weightKg(new BigDecimal("73")).bodyFatKg(new BigDecimal("13")).build()));
        assertEquals(Math.round((370 + 21.6 * 60) * 1.375 * 1.10 / 10.0) * 10, lean.targetKcal());
    }
}
