package com.asdf.board.be.workout.repository;

import com.asdf.board.be.workout.entity.WorkoutLog;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import com.asdf.board.be.global.persistence.BulkWrite;
import java.time.LocalDateTime;
import java.util.Collection;
import org.springframework.data.jpa.repository.EntityGraph;

public interface WorkoutLogRepository extends JpaRepository<WorkoutLog, Long> {

    @Query(value = "SELECT w FROM WorkoutLog w JOIN FETCH w.exercise WHERE w.user.id = :userId AND w.workoutDate BETWEEN :start AND :end AND (:status IS NULL OR w.status = :status) ORDER BY w.startedAt DESC",
           countQuery = "SELECT COUNT(w) FROM WorkoutLog w WHERE w.user.id = :userId AND w.workoutDate BETWEEN :start AND :end AND (:status IS NULL OR w.status = :status)")
    Page<WorkoutLog> findByUserIdAndDateRange(
            @Param("userId") Long userId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end,
            @Param("status") WorkoutLog.Status status,
            Pageable pageable
    );

    Optional<WorkoutLog> findByUserIdAndExerciseIdAndStatus(Long userId, Long exerciseId, WorkoutLog.Status status);

    List<WorkoutLog> findByRoutineIdAndStatus(Long routineId, WorkoutLog.Status status);

    List<WorkoutLog> findByUserIdAndStatus(Long userId, WorkoutLog.Status status);

    @Query("SELECT DISTINCT w.workoutDate FROM WorkoutLog w WHERE w.user.id = :userId AND w.status = com.asdf.board.be.workout.entity.WorkoutLog.Status.completed AND w.workoutDate BETWEEN :start AND :end")
    List<LocalDate> completedDates(@Param("userId") Long userId, @Param("start") LocalDate start, @Param("end") LocalDate end);

    Optional<WorkoutLog> findByIdAndUserId(Long id, Long userId);

    List<WorkoutLog> findByRoutineIdInAndStatus(Collection<Long> routineIds, WorkoutLog.Status status);

    @EntityGraph(attributePaths = "exercise")
    Page<WorkoutLog> findByUserIdAndWorkoutDateBetween(Long userId, LocalDate from, LocalDate to, Pageable pageable);

    @EntityGraph(attributePaths = "exercise")
    Page<WorkoutLog> findByUserIdAndWorkoutDateBetweenAndStatus(
            Long userId, LocalDate from, LocalDate to, WorkoutLog.Status status, Pageable pageable);

    @EntityGraph(attributePaths = "exercise")
    List<WorkoutLog> findByUserIdAndWorkoutDateBetweenAndStatus(
            Long userId, LocalDate from, LocalDate to, WorkoutLog.Status status);

    List<WorkoutLog> findByUserIdAndStatusAndCompletedAtBetween(
            Long userId, WorkoutLog.Status status, LocalDateTime from, LocalDateTime to);

    long countByUserIdAndWorkoutDateBetweenAndStatus(Long userId, LocalDate from, LocalDate to, WorkoutLog.Status status);

    List<WorkoutLog> findByStatusAndStartedAtBefore(WorkoutLog.Status status, LocalDateTime time);

    @Query("select distinct l.workoutDate from WorkoutLog l where l.user.id = :userId and l.status = com.asdf.board.be.workout.entity.WorkoutLog$Status.completed order by l.workoutDate desc")
    List<LocalDate> completedDates(@Param("userId") Long userId);

    @BulkWrite
    @Query("delete from WorkoutLog l where l.id = :id")
    void deleteRow(@Param("id") Long id);
}
