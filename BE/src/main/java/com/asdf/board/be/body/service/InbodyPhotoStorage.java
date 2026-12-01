package com.asdf.board.be.body.service;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

@Component
public class InbodyPhotoStorage {

    private final Path dir;

    public InbodyPhotoStorage(@Value("${vitality.inbody.dir:private-uploads/inbody}") String dir) throws IOException {
        this.dir = Paths.get(dir).toAbsolutePath().normalize();
        Files.createDirectories(this.dir);
    }

    public String store(InputStream in, String extension) throws IOException {
        String key = UUID.randomUUID() + extension;
        Files.copy(in, dir.resolve(key));
        return key;
    }

    public byte[] read(String key) throws IOException {
        Path file = dir.resolve(key).normalize();
        if (!file.startsWith(dir)) throw new IOException("invalid key");
        return Files.readAllBytes(file);
    }

    public void delete(String key) {
        if (key == null) return;
        try {
            Path file = dir.resolve(key).normalize();
            if (file.startsWith(dir)) Files.deleteIfExists(file);
        } catch (IOException ignored) {
        }
    }
}
