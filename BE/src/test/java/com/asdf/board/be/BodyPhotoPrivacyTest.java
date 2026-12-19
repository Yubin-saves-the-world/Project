package com.asdf.board.be;

import com.asdf.board.be.body.repository.PhotoRepository;
import com.asdf.board.be.global.security.TokenService;
import com.asdf.board.be.support.TestMailConfig;
import com.asdf.board.be.user.entity.User;
import com.asdf.board.be.user.repository.UserRepository;
import com.jayway.jsonpath.JsonPath;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.endsWith;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest(properties = {
        "vitality.upload.dir=${java.io.tmpdir}/movid-privacy-public",
        "vitality.photo.dir=${java.io.tmpdir}/movid-privacy-private"})
@AutoConfigureMockMvc
@Import(TestMailConfig.class)
@Transactional
@EnabledIfEnvironmentVariable(named = "DB_URL", matches = ".+")
class BodyPhotoPrivacyTest {

    private static final byte[] JPEG = {(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, (byte) 0xE0, 0, 1, 2, 3};
    private static final Path PUBLIC = Path.of(System.getProperty("java.io.tmpdir"), "movid-privacy-public");
    private static final Path PRIVATE = Path.of(System.getProperty("java.io.tmpdir"), "movid-privacy-private");

    @Autowired MockMvc mvc;
    @Autowired UserRepository userRepository;
    @Autowired TokenService tokenService;
    @Autowired PhotoRepository photoRepository;
    @Autowired(required = false) List<ApplicationRunner> runners = List.of();

    private String mine;
    private String other;

    @BeforeEach
    void setUp() {
        mine = signUp("photo-mine@vitality.dev", "PhotoMine");
        other = signUp("photo-other@vitality.dev", "PhotoOther");
    }

    @Test
    void 체형_사진은_본인만_볼_수_있다() throws Exception {
        long id = upload();

        mvc.perform(get("/api/photos/" + id).header("Authorization", mine))
                .andExpect(jsonPath("$.url").value(endsWith("/api/photos/" + id + "/image")));
        mvc.perform(get("/api/photos/" + id + "/image").header("Authorization", mine))
                .andExpect(status().isOk())
                .andExpect(content().contentType("image/jpeg"))
                .andExpect(content().bytes(JPEG))
                .andExpect(header().string("Cache-Control", containsString("no-store")));
        mvc.perform(get("/api/photos/" + id + "/image").header("Authorization", other))
                .andExpect(status().isForbidden());
        mvc.perform(get("/api/photos/" + id + "/image")).andExpect(status().isUnauthorized());
    }

    @Test
    void 공개_주소로는_체형_사진을_열_수_없다() throws Exception {
        String key = photoRepository.findById(upload()).orElseThrow().getStorageKey();

        assertThat(PUBLIC.resolve(key)).doesNotExist();
        mvc.perform(get("/uploads/" + key)).andExpect(status().isNotFound());
    }

    @Test
    void 이미_공개_폴더에_있던_체형_사진은_서버가_켜질_때_옮긴다() throws Exception {
        long id = upload();
        String key = photoRepository.findById(id).orElseThrow().getStorageKey();
        Files.deleteIfExists(PRIVATE.resolve(key));
        Files.write(PUBLIC.resolve(key), JPEG);
        Path post = PUBLIC.resolve("community-post.jpg");
        Files.write(post, JPEG);

        for (ApplicationRunner runner : runners) runner.run(null);

        assertThat(PUBLIC.resolve(key)).doesNotExist();
        assertThat(post).exists();
        mvc.perform(get("/api/photos/" + id + "/image").header("Authorization", mine))
                .andExpect(status().isOk()).andExpect(content().bytes(JPEG));
    }

    @Test
    void 사진을_지우면_파일도_지운다() throws Exception {
        long id = upload();
        String key = photoRepository.findById(id).orElseThrow().getStorageKey();
        mvc.perform(delete("/api/photos/" + id).header("Authorization", mine)).andExpect(status().isNoContent());

        assertThat(PRIVATE.resolve(key)).doesNotExist();
        assertThat(PUBLIC.resolve(key)).doesNotExist();
    }

    private String signUp(String email, String nickname) {
        User user = User.builder().email(email).passwordHash("x").nickname(nickname).role(User.Role.user).build();
        return "Bearer " + tokenService.issue(userRepository.save(user)).value();
    }

    private long upload() throws Exception {
        String res = mvc.perform(multipart("/api/photos")
                        .file(new MockMultipartFile("image", "front.jpg", "image/jpeg", JPEG))
                        .param("type", "current").param("side", "front").header("Authorization", mine))
                .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
        return JsonPath.parse(res).read("$.photo_id", Long.class);
    }
}
