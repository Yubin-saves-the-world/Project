ALTER TABLE `correction_exercises`
  ADD COLUMN `steps` TEXT NULL COMMENT '단계별 방법. 줄바꿈으로 구분',
  ADD COLUMN `caution` VARCHAR(200) NULL COMMENT '주의사항',
  ADD COLUMN `hold_seconds` INT NULL COMMENT '버티는 동작의 타이머 초. 반복 동작이면 NULL',
  ADD COLUMN `minutes` INT NULL COMMENT '대략 걸리는 시간(분)';

UPDATE `correction_exercises` SET `minutes` = 3, `hold_seconds` = NULL,
  `steps` = '벽에서 반 발 정도 떨어져 등·엉덩이·뒤통수를 벽에 붙입니다.\n팔을 W자로 굽혀 팔꿈치와 손등을 벽에 댑니다.\n팔을 벽에 붙인 채 천천히 위로 밀어 올렸다가 W자로 내립니다.',
  `caution` = '허리가 벽에서 뜨거나 어깨가 귀 쪽으로 올라가지 않게 합니다.'
  WHERE `target_issue` = 'shoulder_tilt' AND `name` = '벽 천사';
UPDATE `correction_exercises` SET `minutes` = 3, `hold_seconds` = 30,
  `steps` = '바르게 앉아 한 손으로 의자 옆을 잡아 어깨를 내립니다.\n반대 손으로 머리를 옆으로 가볍게 당깁니다.\n목 옆이 당기는 느낌에서 30초 유지하고 반대쪽도 합니다.',
  `caution` = '세게 당기거나 반동을 주지 않습니다. 팔이 저리면 멈춥니다.'
  WHERE `target_issue` = 'shoulder_tilt' AND `name` = '목 옆 스트레칭';
UPDATE `correction_exercises` SET `minutes` = 3, `hold_seconds` = NULL,
  `steps` = '밴드를 어깨너비로 잡고 팔을 가슴 높이로 뻗습니다.\n날개뼈를 모으며 밴드를 좌우로 벌립니다.\n천천히 처음 자세로 돌아옵니다.',
  `caution` = '어깨를 으쓱하지 말고 팔꿈치는 살짝만 굽힙니다.'
  WHERE `target_issue` = 'shoulder_tilt' AND `name` = '밴드 풀 어파트';
UPDATE `correction_exercises` SET `minutes` = 4, `hold_seconds` = NULL,
  `steps` = '누워서 무릎을 세우고 발을 골반 너비로 둡니다.\n엉덩이에 힘을 주며 어깨부터 무릎까지 일직선이 되게 들어 올립니다.\n위에서 2초 멈췄다가 천천히 내립니다.',
  `caution` = '허리를 과하게 젖히지 말고 엉덩이 힘으로 올립니다.'
  WHERE `target_issue` = 'pelvis_tilt' AND `name` = '글루트 브릿지';
UPDATE `correction_exercises` SET `minutes` = 2, `hold_seconds` = NULL,
  `steps` = '손은 어깨 아래, 무릎은 골반 아래에 두고 네발 자세를 만듭니다.\n숨을 내쉬며 등을 천장 쪽으로 둥글게 맙니다.\n숨을 들이쉬며 가슴을 앞으로 내밀어 등을 폅니다.',
  `caution` = '아프지 않은 범위에서 천천히 움직입니다.'
  WHERE `target_issue` = 'pelvis_tilt' AND `name` = '고양이-낙타 자세';
UPDATE `correction_exercises` SET `minutes` = 3, `hold_seconds` = 30,
  `steps` = '한쪽 무릎을 꿇고 반대 발을 앞에 둡니다.\n엉덩이에 힘을 주고 골반을 앞으로 천천히 밉니다.\n허벅지 앞이 당기는 느낌에서 30초 유지하고 반대쪽도 합니다.',
  `caution` = '허리를 젖히지 말고, 무릎이 아프면 수건을 깝니다.'
  WHERE `target_issue` = 'pelvis_tilt' AND `name` = '엉덩이 앞쪽 스트레칭';
UPDATE `correction_exercises` SET `minutes` = 2, `hold_seconds` = 5,
  `steps` = '바르게 앉거나 서서 정면을 봅니다.\n턱을 뒤로 밀어 이중턱을 만들듯 당깁니다.\n5초 유지하고 풉니다.',
  `caution` = '고개를 숙이지 말고 시선은 정면에 둡니다.'
  WHERE `target_issue` = 'neck_forward' AND `name` = '턱 당기기';
UPDATE `correction_exercises` SET `minutes` = 2, `hold_seconds` = 30,
  `steps` = '문틀에 팔꿈치를 어깨 높이로 걸칩니다.\n한 발을 앞으로 내디디며 가슴을 앞으로 밉니다.\n가슴 앞쪽이 당기는 느낌에서 30초 유지합니다.',
  `caution` = '어깨 앞이 찌릿하면 팔 높이를 낮춥니다.'
  WHERE `target_issue` = 'neck_forward' AND `name` = '문틀 가슴 스트레칭';
UPDATE `correction_exercises` SET `minutes` = 2, `hold_seconds` = NULL,
  `steps` = '팔을 옆에 내리고 바르게 섭니다.\n날개뼈를 등 가운데로 모으며 가슴을 엽니다.\n2초 유지한 뒤 천천히 풉니다.',
  `caution` = '어깨를 올리지 말고 허리를 젖히지 않습니다.'
  WHERE `target_issue` = 'neck_forward' AND `name` = '날개뼈 모으기';

CREATE TABLE `correction_logs` (
  `log_id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '교정 운동 완료 기록 ID',
  `user_id` BIGINT NOT NULL COMMENT '회원',
  `correction_id` BIGINT NOT NULL COMMENT '교정 운동',
  `done_date` DATE NOT NULL COMMENT '완료한 날(KST)',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '기록 시각',
  PRIMARY KEY (`log_id`),
  UNIQUE KEY `uk_correction_logs_day` (`user_id`, `correction_id`, `done_date`),
  KEY `idx_correction_logs_user_date` (`user_id`, `done_date`),
  CONSTRAINT `fk_correction_logs_user_id` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_correction_logs_correction_id` FOREIGN KEY (`correction_id`) REFERENCES `correction_exercises` (`correction_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='교정 운동 완료 기록(하루 한 번)';
