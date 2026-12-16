package com.asdf.board.be.body.repository;

import com.asdf.board.be.body.entity.InbodyRecord;
import java.time.LocalDate;
import java.util.Optional;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface InbodyRecordRepository extends JpaRepository<InbodyRecord, Long> {

    Page<InbodyRecord> findByUserIdOrderByMeasuredOnDescIdDesc(Long userId, Pageable pageable);

    Optional<InbodyRecord> findFirstByUserIdOrderByMeasuredOnDescIdDesc(Long userId);

    Optional<InbodyRecord> findFirstByUserIdAndMeasuredOnGreaterThanEqualOrderByMeasuredOnDescIdDesc(Long userId, LocalDate since);

    Optional<InbodyRecord> findFirstByUserIdAndMeasuredOnBetweenOrderByMeasuredOnDescIdDesc(Long userId, LocalDate from, LocalDate to);

    Optional<InbodyRecord> findByIdAndUserId(Long id, Long userId);
}
