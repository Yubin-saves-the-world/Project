package com.asdf.board.be.correction.service;

import com.asdf.board.be.body.dto.JudgementDto;
import com.asdf.board.be.body.entity.BodyAnalysis;
import com.asdf.board.be.body.repository.BodyAnalysisRepository;
import com.asdf.board.be.correction.dto.CorrectionDoneDto;
import com.asdf.board.be.correction.dto.CorrectionExerciseDetailDto;
import com.asdf.board.be.correction.dto.CorrectionExerciseDto;
import com.asdf.board.be.correction.dto.CorrectionListDto;
import com.asdf.board.be.correction.dto.PostureDiagnosisDto;
import com.asdf.board.be.correction.entity.CorrectionExercise;
import com.asdf.board.be.correction.entity.CorrectionExercise.TargetIssue;
import com.asdf.board.be.correction.entity.CorrectionLog;
import com.asdf.board.be.correction.repository.CorrectionExerciseRepository;
import com.asdf.board.be.correction.repository.CorrectionLogRepository;
import com.asdf.board.be.global.exception.ApiException;
import com.asdf.board.be.global.exception.ErrorCode;
import com.asdf.board.be.user.service.AccessGuard;
import java.math.BigDecimal;
import java.time.Clock;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.EnumMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.json.JsonMapper;

@Service
@RequiredArgsConstructor
public class CorrectionService {

    private static final int PER_ISSUE = 3;
    private static final int TODAY_SIZE = 3;
    public static final double CAUTION_DEG = 2.5;
    public static final double HIGH_DEG = 5.0;
    private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
    private static final Map<TargetIssue, String> LABELS = Map.of(
            TargetIssue.shoulder_tilt, "어깨 기울기",
            TargetIssue.pelvis_tilt, "골반 기울기",
            TargetIssue.neck_forward, "목 전방 기울기");

    private final CorrectionExerciseRepository corrections;
    private final CorrectionLogRepository logs;
    private final BodyAnalysisRepository analyses;
    private final AccessGuard accessGuard;
    private final JsonMapper jsonMapper;
    private final Clock clock;

    private LocalDate today() {
        return LocalDate.now(clock.withZone(SEOUL));
    }

    @Transactional(readOnly = true)
    public CorrectionListDto list(Long userId, TargetIssue targetIssue) {
        accessGuard.requireOnboarded(userId);
        List<BodyAnalysis> recent = analyses.findTop2ByUserIdAndStatusAndSourceOrderByIdDesc(
                userId, BodyAnalysis.Status.done, BodyAnalysis.Source.photo);
        BodyAnalysis latest = recent.isEmpty() ? null : recent.get(0);
        BodyAnalysis previous = recent.size() > 1 ? recent.get(1) : null;

        List<PostureDiagnosisDto> diagnosis = latest == null ? List.of() : diagnose(latest, previous);
        List<TargetIssue> flagged = flagged(latest, diagnosis);

        LocalDate today = today();
        Set<Long> doneToday = logs.findByUserIdAndDoneDate(userId, today).stream()
                .map(CorrectionLog::getCorrectionId).collect(Collectors.toSet());
        Map<TargetIssue, List<CorrectionExercise>> byIssue = new EnumMap<>(TargetIssue.class);
        for (TargetIssue issue : TargetIssue.values()) {
            byIssue.put(issue, corrections.findByTargetIssueAndIsActiveTrueOrderByIdAsc(issue));
        }

        List<TargetIssue> shown = targetIssue != null ? List.of(targetIssue) : flagged;
        List<CorrectionExerciseDto> items = new ArrayList<>();
        for (TargetIssue issue : shown) {
            byIssue.get(issue).stream().limit(PER_ISSUE)
                    .forEach(c -> items.add(summary(c, doneToday.contains(c.getId()))));
        }

        List<CorrectionExercise> routine = todayRoutine(flagged, byIssue);
        List<CorrectionExerciseDto> todayItems = routine.stream()
                .map(c -> summary(c, doneToday.contains(c.getId()))).toList();
        int minutes = routine.stream().mapToInt(c -> c.getMinutes() == null ? 2 : c.getMinutes()).sum();

        return new CorrectionListDto(
                latest == null ? null : latest.getId(),
                latest == null ? null : latest.getCompletedAt(),
                diagnosis, items, todayItems, minutes, weekDays(userId, today));
    }

    @Transactional(readOnly = true)
    public CorrectionExerciseDetailDto get(Long userId, Long id) {
        accessGuard.requireOnboarded(userId);
        CorrectionExercise c = corrections.findByIdAndIsActiveTrue(id).orElseThrow(ApiException.of(ErrorCode.NOT_FOUND));
        return detail(c, logs.existsByUserIdAndCorrectionIdAndDoneDate(userId, id, today()));
    }

    @Transactional
    public CorrectionDoneDto markDone(Long userId, Long id, boolean done) {
        accessGuard.requireOnboarded(userId);
        corrections.findByIdAndIsActiveTrue(id).orElseThrow(ApiException.of(ErrorCode.NOT_FOUND));
        LocalDate today = today();
        boolean exists = logs.existsByUserIdAndCorrectionIdAndDoneDate(userId, id, today);
        if (done && !exists) {
            logs.saveAndFlush(new CorrectionLog(userId, id, today));
        } else if (!done && exists) {
            logs.deleteDay(userId, id, today);
        }
        return new CorrectionDoneDto(id, done, weekDays(userId, today));
    }

    private int weekDays(Long userId, LocalDate today) {
        return (int) logs.countDays(userId, today.minusDays(6), today);
    }

    static String level(TargetIssue issue, Double value) {
        if (value == null) return "unknown";
        if (issue == TargetIssue.neck_forward) return "reference";
        double v = Math.abs(value);
        if (v >= HIGH_DEG) return "high";
        if (v >= CAUTION_DEG) return "caution";
        return "good";
    }

    private static Double deg(BodyAnalysis a, TargetIssue issue) {
        if (a == null) return null;
        BigDecimal v = switch (issue) {
            case shoulder_tilt -> a.getShoulderTiltDeg();
            case pelvis_tilt -> a.getPelvisTiltDeg();
            case neck_forward -> a.getNeckForwardDeg();
        };
        return v == null ? null : v.doubleValue();
    }

    private static List<PostureDiagnosisDto> diagnose(BodyAnalysis latest, BodyAnalysis previous) {
        List<PostureDiagnosisDto> result = new ArrayList<>();
        for (TargetIssue issue : TargetIssue.values()) {
            Double value = deg(latest, issue);
            if (issue == TargetIssue.neck_forward && value == null) continue;
            result.add(new PostureDiagnosisDto(issue.name(), LABELS.get(issue), value, deg(previous, issue), level(issue, value)));
        }
        return result;
    }

    private List<TargetIssue> flagged(BodyAnalysis latest, List<PostureDiagnosisDto> diagnosis) {
        Set<TargetIssue> issues = new LinkedHashSet<>();
        diagnosis.stream()
                .filter(d -> d.level().equals("high") || d.level().equals("caution"))
                .sorted(Comparator.comparing((PostureDiagnosisDto d) -> !d.level().equals("high"))
                        .thenComparing(d -> -Math.abs(d.valueDeg())))
                .forEach(d -> issues.add(TargetIssue.valueOf(d.issue())));
        if (latest != null && latest.getJudgementsJson() != null) {
            try {
                for (JudgementDto j : jsonMapper.readValue(latest.getJudgementsJson(), new TypeReference<List<JudgementDto>>() { })) {
                    if ("caution".equals(j.level())) issueOf(j.item()).ifPresent(issues::add);
                }
            } catch (RuntimeException ignored) {
            }
        }
        return new ArrayList<>(issues);
    }

    private static List<CorrectionExercise> todayRoutine(
            List<TargetIssue> flagged, Map<TargetIssue, List<CorrectionExercise>> byIssue) {
        List<CorrectionExercise> picked = new ArrayList<>();
        roundRobin(flagged, byIssue, picked);
        roundRobin(Arrays.stream(TargetIssue.values()).filter(i -> !flagged.contains(i)).toList(), byIssue, picked);
        return picked;
    }

    private static void roundRobin(
            List<TargetIssue> issues, Map<TargetIssue, List<CorrectionExercise>> byIssue, List<CorrectionExercise> picked) {
        for (int round = 0; round < PER_ISSUE && picked.size() < TODAY_SIZE; round++) {
            for (TargetIssue issue : issues) {
                List<CorrectionExercise> list = byIssue.get(issue);
                if (picked.size() < TODAY_SIZE && round < list.size()) picked.add(list.get(round));
            }
        }
    }

    public static CorrectionExerciseDetailDto detail(CorrectionExercise c) {
        return detail(c, false);
    }

    public static CorrectionExerciseDetailDto detail(CorrectionExercise c, boolean doneToday) {
        List<String> steps = c.getSteps() == null ? List.of()
                : Arrays.stream(c.getSteps().split("\n")).map(String::trim).filter(s -> !s.isEmpty()).toList();
        return new CorrectionExerciseDetailDto(
                c.getId(), c.getTargetIssue().name(), c.getName(), c.getDurationOrReps(), c.getMediaUrl(), c.getMethod(),
                steps, c.getCaution(), c.getHoldSeconds(), c.getMinutes(), doneToday);
    }

    private static Optional<TargetIssue> issueOf(String item) {
        return Arrays.stream(TargetIssue.values()).filter(i -> i.name().equals(item)).findFirst();
    }

    private static CorrectionExerciseDto summary(CorrectionExercise c, boolean doneToday) {
        return new CorrectionExerciseDto(c.getId(), c.getTargetIssue().name(), c.getName(), c.getDurationOrReps(),
                c.getMediaUrl(), c.getHoldSeconds(), c.getMinutes(), doneToday);
    }
}
