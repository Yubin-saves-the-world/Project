CREATE TABLE `user_wallets` (
  `user_id` BIGINT NOT NULL COMMENT '회원',
  `balance` INT NOT NULL DEFAULT 0 COMMENT '무빗 잔액',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '변경 시각',
  PRIMARY KEY (`user_id`),
  CONSTRAINT `fk_user_wallets_user_id` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_user_wallets_balance` CHECK (`balance` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='무빗 지갑';

CREATE TABLE `gem_ledger` (
  `ledger_id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '이력 ID',
  `user_id` BIGINT NOT NULL COMMENT '회원',
  `delta` INT NOT NULL COMMENT '증감. 적립은 양수, 사용은 음수',
  `balance_after` INT NOT NULL COMMENT '반영 후 잔액',
  `reason` VARCHAR(20) NOT NULL COMMENT '사유',
  `dedupe_key` VARCHAR(100) NOT NULL COMMENT '같은 사건의 중복 처리를 막는 키',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '기록 시각',
  PRIMARY KEY (`ledger_id`),
  UNIQUE KEY `uq_gem_ledger_dedupe` (`user_id`, `reason`, `dedupe_key`),
  KEY `idx_gem_ledger_user_time` (`user_id`, `created_at`),
  CONSTRAINT `fk_gem_ledger_user_id` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_gem_ledger_delta` CHECK (`delta` <> 0),
  CONSTRAINT `ck_gem_ledger_balance` CHECK (`balance_after` >= 0),
  CONSTRAINT `ck_gem_ledger_reason` CHECK (`reason` IN ('set_complete', 'routine_complete', 'shop_coupon'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='무빗 입출금 이력';

ALTER TABLE `coupons`
  ADD COLUMN `gem_cost` INT NOT NULL DEFAULT 0 COMMENT '교환에 필요한 무빗',
  ADD COLUMN `is_demo` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1이면 시연용 가상 쿠폰',
  ADD COLUMN `is_active` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '판매 중 여부',
  ADD CONSTRAINT `ck_coupons_gem_cost` CHECK (`gem_cost` >= 0);

ALTER TABLE `user_coupons`
  ADD COLUMN `code` VARCHAR(16) NULL COMMENT '사용 확인 코드',
  ADD COLUMN `request_key` VARCHAR(64) NULL COMMENT '교환 요청 중복 방지 키',
  ADD COLUMN `gem_spent` INT NOT NULL DEFAULT 0 COMMENT '교환에 쓴 무빗',
  ADD UNIQUE KEY `uq_user_coupons_request` (`user_id`, `request_key`),
  ADD UNIQUE KEY `uq_user_coupons_code` (`code`);

INSERT INTO `partners` (`name`, `contract_start`, `contract_end`) VALUES
  ('시연용 푸드샵', '2026-01-01', '2027-12-31'),
  ('시연용 스포츠몰', '2026-01-01', '2027-12-31'),
  ('시연용 피트니스', '2026-01-01', '2027-12-31');

INSERT INTO `coupons` (`partner_id`, `title`, `discount_desc`, `valid_days`, `gem_cost`, `is_demo`)
SELECT p.partner_id, c.title, c.discount_desc, c.valid_days, c.gem_cost, 1
FROM (
  SELECT '시연용 푸드샵' AS pname, '닭가슴살 10% 할인권' AS title, '닭가슴살 전 품목 10% 할인' AS discount_desc, 30 AS valid_days, 150 AS gem_cost
  UNION ALL SELECT '시연용 푸드샵', '프로틴 15% 할인권', '프로틴 보충제 15% 할인', 30, 300
  UNION ALL SELECT '시연용 스포츠몰', '운동용품 5천원 할인권', '운동용품 3만원 이상 구매 시 5,000원 할인', 30, 300
  UNION ALL SELECT '시연용 피트니스', '헬스장 1일 체험권', '제휴 헬스장 1일 무료 체험', 14, 500
) c JOIN `partners` p ON p.name = c.pname;
