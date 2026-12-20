package com.asdf.board.be.body.repository;

import com.asdf.board.be.body.entity.BodyAnalysis;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDateTime;
import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface BodyAnalysisRepository extends JpaRepository<BodyAnalysis, Long> {
    Page<BodyAnalysis> findByUserIdOrderByCreatedAtDesc(Long userId, Pageable pageable);
    int countByUserIdAndCreatedAtAfter(Long userId, LocalDateTime after);

    int countByUserIdAndCreatedAtGreaterThanEqualAndStatusIn(Long userId, LocalDateTime start, Collection<BodyAnalysis.Status> statuses);

    Optional<BodyAnalysis> findByIdAndUserId(Long id, Long userId);

    Page<BodyAnalysis> findByUserId(Long userId, Pageable pageable);

    boolean existsByUserIdAndStatus(Long userId, BodyAnalysis.Status status);

    long countByUserIdAndStatusInAndCreatedAtGreaterThanEqual(
            Long userId, Collection<BodyAnalysis.Status> statuses, LocalDateTime since);

    List<BodyAnalysis> findByStatusAndCreatedAtBefore(BodyAnalysis.Status status, LocalDateTime time);

    Optional<BodyAnalysis> findFirstByUserIdAndStatusOrderByIdDesc(Long userId, BodyAnalysis.Status status);

    List<BodyAnalysis> findTop2ByUserIdAndStatusAndSourceOrderByIdDesc(
            Long userId, BodyAnalysis.Status status, BodyAnalysis.Source source);

    Optional<BodyAnalysis> findFirstByUserIdAndStatusAndSourceOrderByIdDesc(
            Long userId, BodyAnalysis.Status status, BodyAnalysis.Source source);
}
