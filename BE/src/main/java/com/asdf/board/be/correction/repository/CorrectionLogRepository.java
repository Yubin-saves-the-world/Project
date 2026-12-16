package com.asdf.board.be.correction.repository;

import com.asdf.board.be.correction.entity.CorrectionLog;
import java.time.LocalDate;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface CorrectionLogRepository extends JpaRepository<CorrectionLog, Long> {

    boolean existsByUserIdAndCorrectionIdAndDoneDate(Long userId, Long correctionId, LocalDate doneDate);

    List<CorrectionLog> findByUserIdAndDoneDate(Long userId, LocalDate doneDate);

    @Modifying
    @Query("delete from CorrectionLog l where l.userId = :userId and l.correctionId = :correctionId and l.doneDate = :doneDate")
    int deleteDay(@Param("userId") Long userId, @Param("correctionId") Long correctionId, @Param("doneDate") LocalDate doneDate);

    @Query("select count(distinct l.doneDate) from CorrectionLog l where l.userId = :userId and l.doneDate between :from and :to")
    long countDays(@Param("userId") Long userId, @Param("from") LocalDate from, @Param("to") LocalDate to);
}
