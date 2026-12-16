package com.asdf.board.be.correction.controller;

import com.asdf.board.be.correction.dto.CorrectionDoneDto;
import com.asdf.board.be.correction.dto.CorrectionExerciseDetailDto;
import com.asdf.board.be.correction.dto.CorrectionListDto;
import com.asdf.board.be.correction.entity.CorrectionExercise;
import com.asdf.board.be.correction.service.CorrectionService;
import com.asdf.board.be.global.web.CurrentUser;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@Tag(name = "correction", description = "자세 교정 운동")
@RestController
@RequestMapping("/api/correction-exercises")
@RequiredArgsConstructor
public class CorrectionController {

    private final CorrectionService correctionService;

    @Operation(summary = "교정 운동 목록", description = "최근 사진 분석 각도로 자세를 진단하고(2.5° 이상 주의, 5° 이상 관리 필요), 주의 이상인 항목의 운동과 오늘의 교정 루틴(최대 3개)을 반환합니다. target_issue를 주면 items는 그 항목의 운동입니다.")
    @GetMapping
    public CorrectionListDto list(
            @AuthenticationPrincipal Jwt jwt,
            @RequestParam(value = "target_issue", required = false) CorrectionExercise.TargetIssue targetIssue) {
        return correctionService.list(CurrentUser.id(jwt), targetIssue);
    }

    @Operation(summary = "교정 운동 상세")
    @GetMapping("/{correctionId}")
    public CorrectionExerciseDetailDto get(@AuthenticationPrincipal Jwt jwt, @PathVariable("correctionId") Long correctionId) {
        return correctionService.get(CurrentUser.id(jwt), correctionId);
    }

    @Operation(summary = "오늘 완료 표시", description = "오늘(KST) 한 번만 기록합니다. 여러 번 보내도 같습니다.")
    @PutMapping("/{correctionId}/done")
    public CorrectionDoneDto done(@AuthenticationPrincipal Jwt jwt, @PathVariable("correctionId") Long correctionId) {
        return correctionService.markDone(CurrentUser.id(jwt), correctionId, true);
    }

    @Operation(summary = "오늘 완료 취소")
    @DeleteMapping("/{correctionId}/done")
    public CorrectionDoneDto undo(@AuthenticationPrincipal Jwt jwt, @PathVariable("correctionId") Long correctionId) {
        return correctionService.markDone(CurrentUser.id(jwt), correctionId, false);
    }
}
