ALTER TABLE `user_wallets`
  ADD COLUMN `freeze_count` INT NOT NULL DEFAULT 0 COMMENT '보유한 연속 보호권',
  ADD CONSTRAINT `ck_user_wallets_freeze` CHECK (`freeze_count` BETWEEN 0 AND 2);

ALTER TABLE `gem_ledger` DROP CHECK `ck_gem_ledger_reason`;
ALTER TABLE `gem_ledger`
  ADD CONSTRAINT `ck_gem_ledger_reason` CHECK (`reason` IN ('set_complete', 'routine_complete', 'shop_coupon', 'shop_freeze'));

CREATE TABLE `streak_freeze_uses` (
  `use_id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '사용 ID',
  `user_id` BIGINT NOT NULL COMMENT '회원',
  `protected_date` DATE NOT NULL COMMENT '보호된 날짜',
  `used_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '사용 시각',
  PRIMARY KEY (`use_id`),
  UNIQUE KEY `uq_streak_freeze_day` (`user_id`, `protected_date`),
  CONSTRAINT `fk_streak_freeze_user_id` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='연속 보호권 사용 이력';
