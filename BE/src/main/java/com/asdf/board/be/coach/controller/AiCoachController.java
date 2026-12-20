package com.asdf.board.be.coach.controller;

import com.asdf.board.be.body.entity.BodyAnalysis;
import com.asdf.board.be.body.repository.BodyAnalysisRepository;
import com.asdf.board.be.coach.CoachGuide;
import com.asdf.board.be.coach.CoachPrompt;
import com.asdf.board.be.coach.CoachRecords;
import com.asdf.board.be.partner.repository.StreakFreezeUseRepository;
import com.asdf.board.be.coach.entity.AiChatMessage;
import com.asdf.board.be.coach.repository.AiChatMessageRepository;
import com.asdf.board.be.global.exception.ApiException;
import com.asdf.board.be.global.exception.ErrorCode;
import com.asdf.board.be.global.time.KstTime;
import com.asdf.board.be.user.entity.User;
import com.asdf.board.be.user.repository.UserProfileRepository;
import com.asdf.board.be.user.repository.UserRepository;
import com.asdf.board.be.workout.entity.Routine;
import com.asdf.board.be.workout.entity.WorkoutLog;
import com.asdf.board.be.workout.entity.WorkoutSet;
import com.asdf.board.be.workout.repository.RoutineItemRepository;
import com.asdf.board.be.workout.repository.RoutineRepository;
import com.asdf.board.be.workout.repository.WorkoutLogRepository;
import com.asdf.board.be.workout.repository.WorkoutSetRepository;
import tools.jackson.databind.ObjectMapper;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.transaction.Transactional;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.client.RestTemplate;

import java.time.Duration;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.*;

@Slf4j
@Tag(name = "coach", description = "AI 코치 채팅")
@RestController
@RequestMapping("/api/ai-coach")
@RequiredArgsConstructor
@Transactional
public class AiCoachController {

    private final AiChatMessageRepository chatRepository;
    private final UserRepository userRepository;
    private final BodyAnalysisRepository analysisRepository;
    private final UserProfileRepository profileRepository;
    private final RoutineRepository routineRepository;
    private final RoutineItemRepository routineItemRepository;
    private final WorkoutLogRepository workoutLogRepository;
    private final WorkoutSetRepository workoutSetRepository;

    private final StreakFreezeUseRepository freezeUseRepository;
    private final com.asdf.board.be.body.service.InbodyService inbodyService;

    @Value("${vitality.coach.server-url:}")
    private String coachServerUrl;

    private static final int RECORD_LOOKBACK_DAYS = 365;

    private final RestTemplate restTemplate = coachRestTemplate();

    private static RestTemplate coachRestTemplate() {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(3));
        factory.setReadTimeout(Duration.ofSeconds(90));
        return new RestTemplate(factory);
    }

    @GetMapping("/messages")
    public Map<String, Object> getMessages(@AuthenticationPrincipal Jwt jwt) {
        Long userId = Long.valueOf(jwt.getSubject());
        return Map.of("messages", recent(chatRepository.findTop20ByUser_IdOrderByCreatedAtDescIdDesc(userId)).stream().map(this::toMap).toList());
    }

    @PostMapping("/messages")
    public Map<String, Object> sendMessage(@RequestBody Map<String, Object> body, @AuthenticationPrincipal Jwt jwt) {
        Long userId = Long.valueOf(jwt.getSubject());
        User user = userRepository.findById(userId).orElseThrow(() -> new ApiException(ErrorCode.UNAUTHORIZED));
        String content = (String) body.get("content");
        if (content == null || content.isBlank()) throw new ApiException(ErrorCode.VALIDATION_FAILED);
        if (content.length() > 500) throw new ApiException(ErrorCode.VALIDATION_FAILED);

        List<AiChatMessage> history = recent(chatRepository.findTop10ByUser_IdOrderByCreatedAtDescIdDesc(userId));
        String reply = CoachPrompt.fixedReply(content)
                .or(() -> records(userId, today()).answer(content))
                .or(() -> CoachGuide.planDay(content).map(day -> CoachGuide.plan(day, routineItems(userId, today().plusDays(day)))))
                .or(() -> CoachGuide.answer(content))
                .orElseGet(() -> askCoach(history, userId, content));

        AiChatMessage userMsg = chatRepository.save(AiChatMessage.builder()
                .user(user).role(AiChatMessage.Role.user).content(content).build());
        AiChatMessage assistantMsg = chatRepository.save(AiChatMessage.builder()
                .user(user).role(AiChatMessage.Role.assistant).content(reply).build());

        return Map.of(
                "user_message", toMap(userMsg),
                "assistant_message", toMap(assistantMsg)
        );
    }

    @DeleteMapping("/messages")
    public Map<String, Object> clearMessages(@AuthenticationPrincipal Jwt jwt) {
        Long userId = Long.valueOf(jwt.getSubject());
        List<AiChatMessage> msgs = chatRepository.findByUser_Id(userId);
        chatRepository.deleteAll(msgs);
        return Map.of("deleted", msgs.size());
    }

    private List<AiChatMessage> recent(List<AiChatMessage> newestFirst) {
        List<AiChatMessage> ordered = new ArrayList<>(newestFirst);
        Collections.reverse(ordered);
        return ordered;
    }

    private String askCoach(List<AiChatMessage> history, Long userId, String userContent) {
        if (coachServerUrl == null || coachServerUrl.isBlank()) {
            log.warn("Coach server is not configured (vitality.coach.server-url)");
            throw new ApiException(ErrorCode.AI_UNAVAILABLE);
        }
        List<Map<String, String>> messages = new ArrayList<>();
        for (AiChatMessage m : history) {
            if (m.getRole() == AiChatMessage.Role.assistant && CoachPrompt.isPolite(m.getContent())) {
                if (!messages.isEmpty() && "user".equals(messages.getLast().get("role"))) messages.removeLast();
                continue;
            }
            messages.add(Map.of("role", m.getRole().name(), "content", m.getContent()));
        }
        messages.add(Map.of("role", "user", "content", userContent));

        Map<String, Object> request = new LinkedHashMap<>();
        request.put("system", CoachPrompt.system(buildMemberContext(userId), CoachGuide.facts(userContent)));
        request.put("messages", messages);

        try {
            String reply = requestReply(request);
            if (!CoachPrompt.isPolite(reply)) return reply;
            request.put("messages", List.of(Map.of("role", "user", "content", userContent)));
            return requestReply(request);
        } catch (Exception e) {
            log.warn("Coach server call failed: {}", e.getMessage());
            throw new ApiException(ErrorCode.AI_UNAVAILABLE);
        }
    }

    private String requestReply(Map<String, Object> request) {
        Map<?, ?> response = restTemplate.postForObject(coachServerUrl + "/v1/chat", request, Map.class);
        Object reply = response != null ? response.get("reply") : null;
        if (!(reply instanceof String text) || text.isBlank()) throw new IllegalStateException("empty reply");
        return text;
    }

    private String buildMemberContext(Long userId) {
        StringBuilder sb = new StringBuilder();
        profileRepository.findFirstByUserIdOrderByIdDesc(userId).ifPresent(p -> {
            sb.append("- 신체정보: 키 ").append(p.getHeightCm()).append("cm, 몸무게 ").append(p.getWeightKg())
              .append("kg, 나이 ").append(p.getAge()).append("세, 성별 ").append(p.getGender())
              .append(", 목표 ").append(p.getGoalType()).append(", 주 ").append(p.getWeeklyFrequency())
              .append("회 운동, 경험 ").append(p.getExperienceLevel()).append("\n");
        });
        inbodyService.recent(userId).ifPresent(r -> {
            sb.append("- 최근 인바디(").append(r.getMeasuredOn()).append("): 체중 ").append(r.getWeightKg()).append("kg");
            if (r.getSkeletalMuscleKg() != null) sb.append(", 골격근량 ").append(r.getSkeletalMuscleKg()).append("kg");
            if (r.fatPercent() != null) sb.append(", 체지방률 ").append(r.fatPercent()).append("%");
            if (r.getBmrKcal() != null) sb.append(", 기초대사량 ").append(r.getBmrKcal()).append("kcal");
            if (r.getVisceralFatLevel() != null) sb.append(", 내장지방 레벨 ").append(r.getVisceralFatLevel());
            sb.append("\n");
        });
        var analyses = analysisRepository.findByUserIdOrderByCreatedAtDesc(userId, PageRequest.of(0, 1));
        if (!analyses.isEmpty()) {
            BodyAnalysis a = analyses.getContent().get(0);
            if (a.getStatus() == BodyAnalysis.Status.done) {
                sb.append("- 최근 체형 분석:");
                if (a.getBodyType() != null) sb.append(" 체형 ").append(a.getBodyType()).append(",");
                if (a.getBalanceScore() != null) sb.append(" 균형 점수 ").append(a.getBalanceScore()).append("점,");
                if (a.getShoulderTiltDeg() != null) sb.append(" 어깨 기울기 ").append(a.getShoulderTiltDeg()).append("도,");
                if (a.getPelvisTiltDeg() != null) sb.append(" 골반 기울기 ").append(a.getPelvisTiltDeg()).append("도,");
                if (a.getTextSummary() != null) sb.append(a.getSource() == BodyAnalysis.Source.text
                        ? " 측정 없음, 회원이 직접 적은 몸 상태: " : " 요약: ").append(a.getTextSummary());
                sb.append("\n");
            }
        }
        LocalDate today = today();
        CoachRecords records = records(userId, today);
        sb.append(records.summary());
        Optional<Routine> routine = routineRepository.findByUserIdAndScheduledDate(userId, today);
        routine.ifPresent(r -> {
            List<String> names = routineItems(userId, today);
            sb.append("- 오늘 루틴: ").append(r.getTitle()).append(" (").append(String.join(", ", names)).append(")\n");
        });
        sb.append(completedTodaySummary(userId, today));
        sb.append(pastSummary(userId, today));
        return sb.toString();
    }

    private List<String> routineItems(Long userId, LocalDate date) {
        return routineRepository.findByUserIdAndScheduledDate(userId, date)
                .map(r -> routineItemRepository.findByRoutineIdOrderByOrderNoAsc(r.getId()).stream()
                        .map(it -> it.getExercise().getName() + " " + it.getTargetSets() + "세트 " + it.getTargetReps() + "회").toList())
                .orElse(List.of());
    }

    private LocalDate today() {
        return LocalDate.now(ZoneId.of("Asia/Seoul"));
    }

    private CoachRecords records(Long userId, LocalDate today) {
        LocalDate from = today.minusDays(RECORD_LOOKBACK_DAYS);
        return new CoachRecords(today,
                workoutLogRepository.completedDates(userId, from, today),
                freezeUseRepository.datesSince(userId, from));
    }

    private String pastSummary(Long userId, LocalDate today) {
        List<WorkoutLog> logs = workoutLogRepository
                .findByUserIdAndDateRange(userId, today.minusDays(RECORD_LOOKBACK_DAYS), today.minusDays(1),
                        WorkoutLog.Status.completed, PageRequest.of(0, 60))
                .getContent();
        Map<LocalDate, Set<String>> byDate = new TreeMap<>(Comparator.reverseOrder());
        for (WorkoutLog log : logs) {
            byDate.computeIfAbsent(log.getWorkoutDate(), d -> new LinkedHashSet<>()).add(log.getExercise().getName());
        }
        if (byDate.isEmpty()) return "";
        StringBuilder sb = new StringBuilder("- 지난 운동 기록(최근 5일치):\n");
        byDate.entrySet().stream().limit(5).forEach(e -> sb.append("  ")
                .append(CoachRecords.label(e.getKey())).append(": ")
                .append(String.join(", ", e.getValue().stream().limit(4).toList())).append("\n"));
        return sb.toString();
    }

    private String completedTodaySummary(Long userId, LocalDate today) {
        List<WorkoutLog> logs = workoutLogRepository
                .findByUserIdAndDateRange(userId, today, today, WorkoutLog.Status.completed, PageRequest.of(0, 20))
                .getContent();
        if (logs.isEmpty()) return "- 오늘 완료한 운동: 없음\n";
        List<String> parts = new ArrayList<>();
        for (WorkoutLog log : logs) {
            List<WorkoutSet> doneSets = workoutSetRepository.findByLogIdOrderBySetNoAsc(log.getId()).stream()
                    .filter(WorkoutSet::getIsDone).toList();
            double volume = doneSets.stream().mapToDouble(s -> s.getWeightKg().doubleValue() * s.getReps()).sum();
            parts.add(log.getExercise().getName() + " " + doneSets.size() + "세트(총 볼륨 " + Math.round(volume) + "kg)");
        }
        return "- 오늘 완료한 운동: " + String.join(", ", parts) + "\n";
    }

    private Map<String, Object> toMap(AiChatMessage m) {
        Map<String, Object> map = new LinkedHashMap<>();
        map.put("message_id", m.getId());
        map.put("role", m.getRole().name());
        map.put("content", m.getContent());
        map.put("created_at", KstTime.iso(m.getCreatedAt()));
        return map;
    }
}
