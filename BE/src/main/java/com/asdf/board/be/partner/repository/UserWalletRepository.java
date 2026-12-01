package com.asdf.board.be.partner.repository;

import com.asdf.board.be.partner.entity.UserWallet;
import jakarta.persistence.LockModeType;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface UserWalletRepository extends JpaRepository<UserWallet, Long> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select w from UserWallet w where w.userId = :userId")
    Optional<UserWallet> findForUpdate(@Param("userId") Long userId);

    @Modifying
    @Query(value = "insert ignore into user_wallets (user_id, balance) values (:userId, 0)", nativeQuery = true)
    void createIfAbsent(@Param("userId") Long userId);
}
