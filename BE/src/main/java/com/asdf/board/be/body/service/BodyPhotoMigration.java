package com.asdf.board.be.body.service;

import com.asdf.board.be.body.repository.PhotoRepository;
import java.io.IOException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;

@Slf4j
@Component
@RequiredArgsConstructor
public class BodyPhotoMigration implements ApplicationRunner {

    private final PhotoRepository photoRepository;
    private final BodyPhotoStorage storage;

    @Override
    public void run(ApplicationArguments args) {
        int moved = 0;
        for (String key : photoRepository.findStorageKeys()) {
            try {
                if (storage.moveFromPublic(key)) moved++;
            } catch (IOException e) {
                log.error("Body photo is still in the public folder: {}", key, e);
            }
        }
        if (moved > 0) log.info("Moved {} body photos out of the public folder", moved);
    }
}
