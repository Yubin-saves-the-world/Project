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
public class BodyPhotoStorage {

    private final Path dir;
    private final Path publicDir;

    public BodyPhotoStorage(@Value("${vitality.photo.dir:private-uploads/photos}") String dir,
                            @Value("${vitality.upload.dir:uploads}") String publicDir) throws IOException {
        this.dir = Paths.get(dir).toAbsolutePath().normalize();
        this.publicDir = Paths.get(publicDir).toAbsolutePath().normalize();
        Files.createDirectories(this.dir);
    }

    public String store(InputStream in, String extension) throws IOException {
        String key = UUID.randomUUID() + extension;
        Files.copy(in, dir.resolve(key));
        return key;
    }

    public byte[] read(String key) throws IOException {
        return Files.readAllBytes(resolve(dir, key));
    }

    public void delete(String key) {
        if (key == null) return;
        try {
            Files.deleteIfExists(resolve(dir, key));
        } catch (IOException ignored) {
        }
    }

    public boolean moveFromPublic(String key) throws IOException {
        Path source = resolve(publicDir, key);
        if (!Files.isRegularFile(source)) return false;
        Files.move(source, resolve(dir, key));
        return true;
    }

    private static Path resolve(Path root, String key) throws IOException {
        Path file = root.resolve(key).normalize();
        if (!file.startsWith(root)) throw new IOException("invalid key");
        return file;
    }
}
