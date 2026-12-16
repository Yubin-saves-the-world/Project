package com.asdf.board.be.coach;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.format.TextStyle;
import java.time.temporal.ChronoUnit;
import java.time.temporal.TemporalAdjusters;
import java.util.Collection;
import java.util.Locale;
import java.util.NavigableSet;
import java.util.Optional;
import java.util.TreeSet;
import java.util.regex.Pattern;

public final class CoachRecords {

    private static final Pattern SPECIFIC = Pattern.compile(
            "가슴|등 ?운동|하체|어깨|팔|코어|복근|스쿼트|프레스|로우|컬|플랭크|크런치|푸시업|풀다운|레이즈|딥스");
    private static final Pattern STREAK = Pattern.compile(
            "연속.{0,12}(며칠|몇 ?일)|(며칠|몇 ?일).{0,6}연속");
    private static final Pattern REST = Pattern.compile(
            "(며칠|몇 ?일).{0,14}(쉬었|쉰|쉬고 있|안 ?했|안 ?한|안 ?하고|하지 ?않|못 ?했|빠졌|빠진|걸렀)");
    private static final Pattern LAST = Pattern.compile(
            "(마지막|최근).{0,16}(언제|날짜|며칠)|언제.{0,6}(마지막|운동했)|(마지막|최근).{0,6}운동(한|했던)? ?(날|게)");
    private static final Pattern WEEK = Pattern.compile(
            "이번 ?주.{0,14}(몇 ?번|며칠|몇 ?일|몇 ?회).{0,6}(했|운동)");

    private final LocalDate today;
    private final NavigableSet<LocalDate> workouts;
    private final NavigableSet<LocalDate> protectedDates;

    public CoachRecords(LocalDate today, Collection<LocalDate> workouts, Collection<LocalDate> protectedDates) {
        this.today = today;
        this.workouts = new TreeSet<>(workouts).headSet(today, true);
        this.protectedDates = new TreeSet<>(protectedDates);
    }

    public Optional<LocalDate> lastDate() {
        return workouts.isEmpty() ? Optional.empty() : Optional.of(workouts.last());
    }

    public int streak() {
        LocalDate day = covered(today) ? today : today.minusDays(1);
        int count = 0;
        while (covered(day)) {
            if (workouts.contains(day)) count++;
            day = day.minusDays(1);
        }
        return count;
    }

    public long emptyDays() {
        return lastDate().map(last -> Math.max(0, ChronoUnit.DAYS.between(last, today) - 1)).orElse(0L);
    }

    public long weekCount() {
        LocalDate monday = today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
        return workouts.tailSet(monday, true).size();
    }

    private boolean covered(LocalDate day) {
        return workouts.contains(day) || protectedDates.contains(day);
    }

    public String summary() {
        StringBuilder sb = new StringBuilder("- 오늘 날짜: ").append(label(today)).append("\n");
        if (lastDate().isEmpty()) {
            return sb.append("- 최근 1년 운동 기록: 없음\n").toString();
        }
        sb.append("- 마지막 운동한 날: ").append(label(workouts.last())).append(" (").append(ago(workouts.last())).append(")\n");
        sb.append("- 마지막 운동 뒤 어제까지 운동 없이 지난 날: ").append(emptyDays()).append("일\n");
        sb.append("- 현재 연속 운동: ").append(streak()).append("일\n");
        sb.append("- 이번 주(월요일부터) 운동한 날: ").append(weekCount()).append("일\n");
        return sb.toString();
    }

    public Optional<String> answer(String question) {
        if (question == null || SPECIFIC.matcher(question).find()) return Optional.empty();
        boolean streakAsked = STREAK.matcher(question).find();
        boolean restAsked = REST.matcher(question).find();
        boolean lastAsked = LAST.matcher(question).find();
        boolean weekAsked = WEEK.matcher(question).find();
        if (!streakAsked && !restAsked && !lastAsked && !weekAsked) return Optional.empty();
        if (lastDate().isEmpty()) return Optional.of("최근 1년 안에는 완료한 운동 기록이 없어. …오늘 하나 남기면 거기부터 세 줄게.");
        if (weekAsked) {
            return Optional.of("이번 주는 월요일부터 " + weekCount() + "일 운동했어. …세는 건 내가 할게.");
        }
        if (streakAsked) {
            int count = streak();
            if (count == 0) return Optional.of("지금 연속 기록은 0일이야. 마지막 운동은 " + label(workouts.last()) + "이었어. …다시 1일부터 하면 돼.");
            return Optional.of("지금 " + count + "일 연속이야." + (workouts.contains(today) ? " 오늘 것까지 들어갔어." : " 오늘 건 아직 없어.") + " …세고 있었던 건 아니야.");
        }
        LocalDate last = workouts.last();
        if (last.equals(today)) {
            LocalDate before = workouts.lower(today);
            String earlier = before == null ? "" : " 그 전 운동은 " + label(before) + "이야.";
            return Optional.of((restAsked ? "안 쉬었어. 오늘 운동했잖아." : "마지막 운동은 오늘이야.") + earlier);
        }
        if (emptyDays() == 0) {
            return Optional.of((restAsked ? "안 쉬었어. 어제도 했어." : "마지막 운동은 어제, " + label(last) + "이야.") + " 오늘 건 아직 없어.");
        }
        String fact = "마지막 운동은 " + label(last) + ", " + ago(last) + "이야. 그 뒤로 어제까지 " + emptyDays() + "일 비었고 오늘 건 아직 없어.";
        return Optional.of(fact + " …따지는 건 아니야.");
    }

    private String ago(LocalDate day) {
        long days = ChronoUnit.DAYS.between(day, today);
        return days == 0 ? "오늘" : days == 1 ? "어제" : days + "일 전";
    }

    public static String label(LocalDate day) {
        return day.getMonthValue() + "월 " + day.getDayOfMonth() + "일("
                + day.getDayOfWeek().getDisplayName(TextStyle.SHORT, Locale.KOREAN) + ")";
    }
}
