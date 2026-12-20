package com.asdf.board.be.body.service;

import com.asdf.board.be.body.dto.InbodyDto;
import com.asdf.board.be.body.dto.InbodyRequest;
import com.asdf.board.be.body.entity.InbodyRecord;
import com.asdf.board.be.body.repository.InbodyRecordRepository;
import com.asdf.board.be.global.exception.ApiException;
import com.asdf.board.be.global.exception.ErrorCode;
import com.asdf.board.be.user.repository.UserRepository;
import java.io.IOException;
import java.io.InputStream;
import java.time.Clock;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

@Service
@RequiredArgsConstructor
public class InbodyService {

    public static final int RECENT_DAYS = 90;
    public static final int ANALYSIS_WINDOW_DAYS = 30;
    private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

    private final InbodyRecordRepository repository;
    private final UserRepository userRepository;
    private final InbodyPhotoStorage storage;
    private final Clock clock;

    @Transactional(readOnly = true)
    public List<InbodyDto> list(Long userId, int page, int pageSize) {
        if (page < 1 || pageSize < 1 || pageSize > 50) throw new ApiException(ErrorCode.VALIDATION_FAILED);
        return repository.findByUserIdOrderByMeasuredOnDescIdDesc(userId, PageRequest.of(page - 1, pageSize))
                .map(InbodyDto::from).getContent();
    }

    @Transactional
    public InbodyDto create(Long userId, InbodyRequest request) {
        LocalDate today = LocalDate.now(clock.withZone(SEOUL));
        LocalDate measuredOn = request.measuredOn() == null ? today : request.measuredOn();
        if (measuredOn.isAfter(today) || measuredOn.isBefore(LocalDate.of(2000, 1, 1))) {
            throw new ApiException(ErrorCode.VALIDATION_FAILED);
        }
        if (request.bodyFatKg() != null && request.bodyFatKg().compareTo(request.weightKg()) >= 0) {
            throw new ApiException(ErrorCode.VALIDATION_FAILED);
        }
        InbodyRecord record = InbodyRecord.builder()
                .user(userRepository.findById(userId).orElseThrow(() -> new ApiException(ErrorCode.UNAUTHORIZED)))
                .measuredOn(measuredOn)
                .weightKg(request.weightKg())
                .skeletalMuscleKg(request.skeletalMuscleKg())
                .bodyFatKg(request.bodyFatKg())
                .bodyFatPercent(request.bodyFatPercent())
                .bmrKcal(request.bmrKcal())
                .visceralFatLevel(request.visceralFatLevel())
                .inbodyScore(request.inbodyScore())
                .source("photo".equals(request.source()) ? InbodyRecord.Source.photo : InbodyRecord.Source.manual)
                .build();
        return InbodyDto.from(repository.save(record));
    }

    @Transactional
    public InbodyDto attachPhoto(Long userId, Long id, MultipartFile file) {
        InbodyRecord record = owned(userId, id);
        if (file == null || file.isEmpty()) throw new ApiException(ErrorCode.VALIDATION_FAILED);
        String type = imageType(file);
        if (type == null) throw new ApiException(ErrorCode.INVALID_IMAGE);
        try (InputStream in = file.getInputStream()) {
            String key = storage.store(in, type.equals("image/png") ? ".png" : ".jpg");
            storage.delete(record.getPhotoKey());
            record.setPhotoKey(key);
            record.setPhotoContentType(type);
        } catch (IOException e) {
            throw new ApiException(ErrorCode.INTERNAL_ERROR);
        }
        return InbodyDto.from(record);
    }

    @Transactional(readOnly = true)
    public Photo photo(Long userId, Long id) {
        InbodyRecord record = owned(userId, id);
        if (record.getPhotoKey() == null) throw new ApiException(ErrorCode.NOT_FOUND);
        try {
            return new Photo(storage.read(record.getPhotoKey()), record.getPhotoContentType());
        } catch (IOException e) {
            throw new ApiException(ErrorCode.NOT_FOUND);
        }
    }

    @Transactional
    public void delete(Long userId, Long id) {
        InbodyRecord record = owned(userId, id);
        storage.delete(record.getPhotoKey());
        repository.delete(record);
    }

    @Transactional(readOnly = true)
    public Optional<InbodyRecord> recent(Long userId) {
        LocalDate today = LocalDate.now(clock.withZone(SEOUL));
        return repository.findFirstByUserIdAndMeasuredOnGreaterThanEqualOrderByMeasuredOnDescIdDesc(
                userId, today.minusDays(RECENT_DAYS));
    }

    @Transactional(readOnly = true)
    public Optional<InbodyRecord> near(Long userId, LocalDate date) {
        return repository.findFirstByUserIdAndMeasuredOnBetweenOrderByMeasuredOnDescIdDesc(
                userId, date.minusDays(ANALYSIS_WINDOW_DAYS), date);
    }

    private InbodyRecord owned(Long userId, Long id) {
        return repository.findByIdAndUserId(id, userId).orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
    }

    private static String imageType(MultipartFile file) {
        try (InputStream in = file.getInputStream()) {
            byte[] h = in.readNBytes(8);
            if (h.length >= 3 && (h[0] & 0xFF) == 0xFF && (h[1] & 0xFF) == 0xD8 && (h[2] & 0xFF) == 0xFF) {
                return "image/jpeg";
            }
            if (h.length >= 8 && (h[0] & 0xFF) == 0x89 && h[1] == 'P' && h[2] == 'N' && h[3] == 'G') {
                return "image/png";
            }
            return null;
        } catch (IOException e) {
            return null;
        }
    }

    public record Photo(byte[] bytes, String contentType) {
    }
}
