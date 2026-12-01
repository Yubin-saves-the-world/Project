package com.asdf.board.be.body.controller;

import com.asdf.board.be.body.dto.InbodyDto;
import com.asdf.board.be.body.dto.InbodyRequest;
import com.asdf.board.be.body.service.InbodyService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.util.List;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

@Tag(name = "body", description = "체형 분석")
@RestController
@RequestMapping("/api/inbody")
@RequiredArgsConstructor
public class InbodyController {

    private final InbodyService service;

    private static Long userId(Jwt jwt) {
        return Long.valueOf(jwt.getSubject());
    }

    @Operation(summary = "인바디 기록 목록", description = "측정일 최신순.")
    @GetMapping
    public Map<String, List<InbodyDto>> list(
            @AuthenticationPrincipal Jwt jwt,
            @RequestParam(value = "page", defaultValue = "1") int page,
            @RequestParam(value = "page_size", defaultValue = "20") int pageSize) {
        return Map.of("items", service.list(userId(jwt), page, pageSize));
    }

    @Operation(summary = "인바디 기록 저장", description = "measured_on을 생략하면 오늘(KST). 결과지 사진은 PUT /{id}/photo로 따로 올린다.")
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public InbodyDto create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody InbodyRequest request) {
        return service.create(userId(jwt), request);
    }

    @Operation(summary = "인바디 결과지 사진 첨부", description = "JPG/PNG. 이미 있으면 교체한다.")
    @PutMapping(value = "/{id}/photo", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public InbodyDto attachPhoto(@AuthenticationPrincipal Jwt jwt, @PathVariable("id") Long id,
                                 @RequestPart("image") MultipartFile image) {
        return service.attachPhoto(userId(jwt), id, image);
    }

    @Operation(summary = "인바디 결과지 사진", description = "본인 기록의 사진만 내려준다.")
    @GetMapping("/{id}/photo")
    public ResponseEntity<byte[]> photo(@AuthenticationPrincipal Jwt jwt, @PathVariable("id") Long id) {
        InbodyService.Photo photo = service.photo(userId(jwt), id);
        return ResponseEntity.ok()
                .contentType(MediaType.parseMediaType(photo.contentType()))
                .cacheControl(CacheControl.noStore().cachePrivate())
                .body(photo.bytes());
    }

    @Operation(summary = "인바디 기록 삭제", description = "결과지 사진도 함께 지운다.")
    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable("id") Long id) {
        service.delete(userId(jwt), id);
    }
}
