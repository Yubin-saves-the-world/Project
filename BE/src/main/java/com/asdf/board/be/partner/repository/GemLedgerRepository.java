package com.asdf.board.be.partner.repository;

import com.asdf.board.be.partner.entity.GemLedger;
import java.time.LocalDateTime;
import java.util.Collection;
import java.util.List;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface GemLedgerRepository extends JpaRepository<GemLedger, Long> {

    boolean existsByUserIdAndReasonAndDedupeKey(Long userId, String reason, String dedupeKey);

    @Query("select coalesce(sum(l.delta), 0) from GemLedger l where l.userId = :userId and l.delta > 0 and l.createdAt >= :from and (:reason is null or l.reason = :reason)")
    int earnedSince(@Param("userId") Long userId, @Param("from") LocalDateTime from, @Param("reason") String reason);

    @Query("select coalesce(sum(l.delta), 0) from GemLedger l where l.userId = :userId and l.reason = :reason and l.dedupeKey in :keys")
    int sumByKeys(@Param("userId") Long userId, @Param("reason") String reason, @Param("keys") Collection<String> keys);

    List<GemLedger> findByUserIdOrderByIdDesc(Long userId, Pageable pageable);
}
