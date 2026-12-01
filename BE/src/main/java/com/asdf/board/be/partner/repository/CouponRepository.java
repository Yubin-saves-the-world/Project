package com.asdf.board.be.partner.repository;

import com.asdf.board.be.partner.entity.Coupon;
import java.time.LocalDate;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface CouponRepository extends JpaRepository<Coupon, Long> {

    @Query("select c from Coupon c join fetch c.partner p where c.active = true and c.gemCost > 0 and p.contractStart <= :today and p.contractEnd >= :today order by c.gemCost asc, c.id asc")
    List<Coupon> findOnSale(@Param("today") LocalDate today);
}
