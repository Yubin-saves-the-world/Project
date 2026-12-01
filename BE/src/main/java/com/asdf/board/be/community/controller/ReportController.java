package com.asdf.board.be.community.controller;

import com.asdf.board.be.community.dto.ReportDto;
import com.asdf.board.be.community.dto.ReportPageDto;
import com.asdf.board.be.community.dto.ReportRequest;
import com.asdf.board.be.community.entity.Report;
import com.asdf.board.be.community.repository.ReportRepository;
import com.asdf.board.be.community.service.CommunityService;
import com.asdf.board.be.global.exception.ApiException;
import com.asdf.board.be.global.exception.ErrorCode;
import com.asdf.board.be.global.time.Times;
import com.asdf.board.be.global.web.PageParams;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

@Tag(name = "community", description = "커뮤니티")
@RestController
@RequestMapping("/api/reports")
@RequiredArgsConstructor
public class ReportController {

    private final CommunityService communityService;
    private final ReportRepository reportRepository;

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public void report(@RequestBody ReportRequest req, @AuthenticationPrincipal Jwt jwt) {
        communityService.report(req, Long.valueOf(jwt.getSubject()));
    }

    @GetMapping
    public ReportPageDto mine(
            @AuthenticationPrincipal Jwt jwt,
            @RequestParam(value = "page", defaultValue = "1") int page,
            @RequestParam(value = "page_size", defaultValue = "20") int pageSize) {
        if (page < 1 || pageSize < 1 || pageSize > PageParams.MAX_SIZE) {
            throw new ApiException(ErrorCode.VALIDATION_FAILED);
        }
        Page<Report> result = reportRepository.findByReporterId(
                Long.valueOf(jwt.getSubject()), PageParams.of(page, pageSize, Sort.by(Sort.Direction.DESC, "id")));
        return new ReportPageDto(result.getContent().stream().map(ReportController::dto).toList(),
                page, pageSize, (int) result.getTotalElements());
    }

    private static ReportDto dto(Report r) {
        return new ReportDto(r.getId(), r.getTargetType().name(), r.getTargetId(), r.getReason().name(),
                r.getDetail(), r.getStatus().name(), Times.offset(r.getCreatedAt()));
    }
}
