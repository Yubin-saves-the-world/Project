package com.asdf.board.be.partner.repository;

import com.asdf.board.be.partner.entity.StreakFreezeUse;
import java.time.LocalDate;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface StreakFreezeUseRepository extends JpaRepository<StreakFreezeUse, Long> {

    boolean existsByUserIdAndProtectedDate(Long userId, LocalDate protectedDate);

    @Query("select f.protectedDate from StreakFreezeUse f where f.userId = :userId and f.protectedDate >= :from order by f.protectedDate")
    List<LocalDate> datesSince(@Param("userId") Long userId, @Param("from") LocalDate from);
}
