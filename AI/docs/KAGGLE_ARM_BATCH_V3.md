# Kaggle 상완 라벨링 묶음 v3

2026-12-07에 Kaggle 공개 자료를 다시 받아 상완 라벨링 후보 42개를 준비했습니다. 최종 윤곽 등급은 아직 하나도 저장하지 않았고 사람이 라벨링 화면에서 저장합니다.

## 자료

- `unidpro/body-measurements-image-dataset`(78장, 6명): 자동 검사 통과 15개 중 육안 확인 3개. 가까이 찍은 상체 사진은 크롭에 가슴·몸통이 주로 담겨 제외했습니다. 이전 묶음과 같은 사람일 수 있어 `kgv3_bm_personN`(원본 폴더 번호)을 붙였습니다.
- `tapakah68/supervisely-filtered-segmentation-person-dataset`(2,667장): 자동 검사 통과 856개 → 근접 크롭 제외 465개 → 앞쪽 200개를 육안 확인해 39개 승인. 나머지 265개는 아직 보지 않았습니다. 이전 `kaggle_arm_batch_v2`(같은 자료에서 9장)와 사진이 겹칠 수 있습니다.

## 자동 검사

MediaPipe 자세 검출(신뢰도 0.7) → `upper_arm_box` → 짧은 축 64px·긴 축 128px 이상 → 크롭의 피부색 비율 0.4 이상 → 크롭이 사진 면적의 8% 미만이고 길쭉한 것. 피부색 비율은 머리카락·갈색 옷·모래에서도 높게 나와 육안 확인 없이 쓰지 않습니다.

## 육안 확인에서 제외한 것

여러 사람이 나온 사진, 아동·영유아, 수영복·속옷·비치는 옷, 머리카락·소매·손이 상완을 가린 크롭, 크롭이 상완이 아닌 것, 흐림·저해상도.

## 위치와 실행

- 후보·결정 기록·도구: `AI/.runtime/kaggle_screening_v3/`(`tools/decisions.json`에 승인·제외 이유)
- 라벨링 묶음: `AI/.runtime/kaggle_arm_batch_v3`

```sh
.venv/bin/python scripts/label_contours.py --dataset .runtime/kaggle_arm_batch_v3 --port 8002
```

인물 ID는 사진별 임시값입니다. 같은 사람이 여러 사진에 있으면(예: 같은 드레스·장소) 라벨링 때 같은 ID로 맞춰 주세요. 사진·크롭·라벨은 `.runtime`에만 두고 Git에 올리지 않습니다. Kaggle 자료는 CC BY-NC-ND 4.0입니다.
