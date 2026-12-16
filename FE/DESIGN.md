---
name: MOVID
description: 매일 여는 운동 메모 — 흰 종이 위 파란 펜 한 자루와 옆에서 한마디 거드는 까냥
colors:
  movid-blue: "#4361EE"
  blue-mist: "#EDF1FF"
  home-tint: "#EEF1FD"
  avatar-wash: "#E8ECFF"
  periwinkle-line: "#9FA6E2"
  stamp-orange: "#E8590C"
  ink: "#1C1C1C"
  slate: "#808791"
  hairline: "#E7E9F0"
  paper-soft: "#F5F6FA"
  paper: "#FFFFFF"
  signal-red: "#CC493D"
typography:
  headline:
    fontFamily: "CapstoneUIMedium (Pretendard Variable), NotoSansKR, sans-serif"
    fontSize: "21px"
    fontWeight: 500
    lineHeight: 1.43
  title:
    fontFamily: "CapstoneUIMedium (Pretendard Variable), NotoSansKR, sans-serif"
    fontSize: "20px"
    fontWeight: 500
    lineHeight: 1.4
  title-small:
    fontFamily: "CapstoneUIMedium (Pretendard Variable), NotoSansKR, sans-serif"
    fontSize: "16px"
    fontWeight: 500
    lineHeight: 1.5
  body:
    fontFamily: "CapstoneUI (Pretendard Variable), NotoSansKR, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.5
  body-secondary:
    fontFamily: "CapstoneUI (Pretendard Variable), NotoSansKR, sans-serif"
    fontSize: "13px"
    fontWeight: 400
    lineHeight: 1.54
  caption:
    fontFamily: "CapstoneUI (Pretendard Variable), NotoSansKR, sans-serif"
    fontSize: "12px"
    fontWeight: 400
    lineHeight: 1.5
  label:
    fontFamily: "CapstoneUI (Pretendard Variable), NotoSansKR, sans-serif"
    fontSize: "11px"
    fontWeight: 400
    lineHeight: 1.55
rounded:
  xs: "4px"
  sm: "12px"
  md: "14px"
  lg: "16px"
  xl: "20px"
  xxl: "24px"
spacing:
  sm: "8px"
  md: "12px"
  base: "16px"
  gutter: "20px"
  page: "24px"
components:
  button-primary:
    backgroundColor: "{colors.movid-blue}"
    textColor: "{colors.paper}"
    typography: "{typography.title-small}"
    rounded: "{rounded.md}"
    height: "54px"
  button-outline:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.movid-blue}"
    rounded: "{rounded.md}"
    height: "50px"
  input-field:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    rounded: "{rounded.md}"
    padding: "16px"
  card:
    backgroundColor: "{colors.paper}"
    rounded: "{rounded.xl}"
  chip-selected:
    backgroundColor: "{colors.blue-mist}"
    textColor: "{colors.ink}"
    rounded: "{rounded.sm}"
  bottom-nav:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.slate}"
    height: "84px"
  snackbar:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.paper}"
    rounded: "{rounded.sm}"
---

# Design System: MOVID

## Overview

**Creative North Star: "냉장고에 붙은 운동 메모"**

MOVID의 화면은 냉장고 문에 자석으로 붙여 둔 메모 한 장처럼 읽힌다. 하얀 종이(`paper`) 위에 파란 펜(`movid-blue`) 하나로 오늘 할 일을 또렷하게 적고, 나머지는 연필 같은 회색(`slate`)과 아주 연한 파랑 면으로 정리한다. 하루에 여러 번, 짧게, 운동하다 땀 난 손으로 여는 앱이라 한눈에 "지금 할 일 하나"가 보여야 한다.

메모 옆에는 늘 까냥이 있다. 고양이 코치 일러스트와 말풍선이 화면의 유일한 장식이자 목소리이고, 무빗·불꽃·쿠폰 같은 아이템 그림이 작은 보상의 즐거움을 맡는다. 그 밖의 표면은 평평하고 단정하다. 그림자 대신 얇은 테두리(`hairline`)와 연한 면(`paper-soft`, `home-tint`)으로 구역을 나누고, 모서리는 12~24px로 부드럽게 둥글린다.

화면 폭은 최대 520px로 묶여 휴대폰 한 손 사용에 맞춘다. 현재 구현은 iOS와 안드로이드에 같은 화면을 쓰며, PRODUCT.md의 `adaptive` 결정(OS별 관례)은 아직 반영되지 않았다.

**Key Characteristics:**
- 흰 종이 + 파란 펜 하나: 강조색은 무비드 블루 하나뿐이다.
- 평평한 면, 얇은 테두리, 부드러운 모서리(12~24px). 그림자는 말풍선과 시트 같은 떠 있는 것에만.
- 한 화면에 주요 행동 하나. 파란 채움 버튼은 그 행동에만 쓴다.
- 까냥 일러스트와 아이템 그림이 개성을 맡고, 나머지 UI는 조용하다.
- 한 글꼴(Pretendard 가변, 앱 안 이름 `CapstoneUI`), 두 굵기(Regular·Medium).

## Colors

흰 종이와 잉크 위에 파랑 하나, 그리고 그 파랑을 아주 묽게 탄 면 몇 가지로 이루어진 팔레트다.

### Primary
- **무비드 블루** (movid-blue): 주요 버튼 채움, 선택된 요일·탭, 링크형 버튼 글자, 진행 막대, 아이콘 강조. 인수인계 문서(2026-10-28)에서는 같은 색을 "앱 하이 블루"라고 불렀다. 삭제 메뉴와 삭제 확인 버튼도 이 파랑을 쓴다.
- **블루 미스트** (blue-mist): 선택된 칩, 하단 탭 표시, 선택된 신고 사유처럼 "골라진 상태"의 배경.
- **홈 틴트** (home-tint): 홈의 다음에 할 운동 줄, '이어서 운동하기' 줄, 진행 막대의 빈 부분.
- **아바타 워시** (avatar-wash): 기본 프로필 원의 배경.
- **페리윙클 라인** (periwinkle-line): 파랑 계열 표면 위에서 쓰는 강조 테두리.

### Tertiary
- **도장 주황** (stamp-orange): 까냥 보상 도장의 테두리와 글자. 보상 순간에만 쓴다.

### Neutral
- **잉크** (ink): 본문과 제목 글자, 스낵바 배경.
- **슬레이트** (slate): 보조 설명, 날짜, 비활성 아이콘, 하단 탭의 선택 안 된 항목.
- **헤어라인** (hairline): 카드·입력칸·버튼 외곽선, 구분선, 드래그 손잡이.
- **페이퍼 소프트** (paper-soft): 홈 섹션 사이 8px 띠, 통계 막대 배경, 은은한 면.
- **페이퍼** (paper): 화면 배경과 카드 면. 앱 배경은 항상 흰색이다.
- **시그널 레드** (signal-red): 입력 오류 문구와 차단·버리기 같은 경고 안내. 삭제 확인에는 쓰지 않는다(그건 무비드 블루).

### Named Rules
**The One Pen Rule.** 강조는 무비드 블루 하나로만 한다. 두 번째 강조색을 들이지 않는다. 도장 주황은 보상 도장 전용이다.

**The Watered Blue Rule.** 넓은 면에 색이 필요하면 파랑을 묽게 탄 면(blue-mist, home-tint, avatar-wash)을 쓴다. 회색 면은 paper-soft 하나다.

## Typography

**Body Font:** Pretendard Variable (앱 안 글꼴 이름 `CapstoneUI`, 저작권 길형진; 대체 NotoSansKR)
**Medium Font:** 같은 글꼴의 Medium 굵기를 별도 이름 `CapstoneUIMedium`으로 등록해 쓴다.
**Label Font:** Inter는 한 곳(라벨 스타일)에만 남아 있다.

**Character:** 한글을 또박또박 읽히게 하는 중립적인 고딕 하나로 모든 화면을 쓴다. 위계는 크기와 Medium 굵기만으로 만든다.

### Hierarchy
- **Headline** (Medium, 21px, 줄높이 30px): 홈의 루틴 제목처럼 화면에서 가장 먼저 읽힐 한 줄.
- **Title** (Medium, 20px, 28px): 상단 앱바 제목, 다이얼로그 제목.
- **Title Small** (Medium, 15~16px, 22~24px): 카드 제목, 목록 항목 제목, 버튼 글자(15px).
- **Body** (Regular, 14px, 21px): 기본 본문과 입력값.
- **Body Secondary** (Regular, 13px, 20px): 보조 설명, 섹션 라벨(슬레이트 색).
- **Caption** (Regular, 12px, 18px): 날짜, 작은 안내, 타일 설명. 앱에서 가장 많이 쓰는 크기다.
- **Label** (Regular, 11px, 16~17px): 요일 글자 같은 최소 크기. 11px보다 작게 쓰지 않는다.

### Named Rules
**The Two Weights Rule.** 굵기는 Regular와 Medium 둘뿐이다. 굵게(Bold)나 얇게(Light)를 쓰지 않는다. `ReferenceStyle.text()`가 Medium일 때 `CapstoneUIMedium` 글꼴로 바꾼다.

**The Line-Height Pair Rule.** 글자 크기는 항상 줄높이와 쌍으로 지정한다(`ReferenceStyle.text(크기, 줄높이)`). 지금 쓰는 쌍: 11/17, 12/18, 13/20, 14/21, 15/22, 16/24, 20/28, 21/30, 24/32.

## Layout

- 본문은 화면 가운데 최대 폭 520px로 묶는다(`ConstrainedBox(maxWidth: 520)`). 하단 시트도 같은 폭을 넘지 않는다.
- 목록 화면의 좌우 여백은 20px, 단독 입력·안내 화면은 24px. 카드 안쪽은 16px.
- 간격 리듬은 8 / 12 / 16 / 20 / 24px. 섹션 라벨 위 24px, 아래 10px.
- 홈은 섹션마다 위쪽에 8px `paper-soft` 띠를 두어 구역을 나눈다(`HomeSection`). 함께 읽어야 하는 것은 띠로 끊지 않는다(`band: false`).
- 홈 순서: 날짜 + 알약(연속 운동·무빗·내 정보) → 인사 제목("○○님, 오늘은 운동하는 날") → 요일 타일 → 오늘 루틴 카드 → 식단·자세 교정 타일 2개 → 이번 주 미션 → (새 소식이 있을 때만) 까냥 말풍선 → 운동 기록. 묶음 사이는 28px, 묶음 안은 8~12px. 좌우 20~24px. 한 화면에 꽉 찬 버튼은 1개(2026-12-01 정리).
- 하단 주요 버튼은 화면 아래에 고정하거나, 짧은 화면에서는 내용과 함께 스크롤한다(`ReferencePage.scrollFooter`). 입력 오류 문구가 버튼을 밀어내면 안 된다.
- 1.3배 큰 글꼴과 320px 폭에서도 넘치지 않아야 한다. 좁아지면 `FittedBox`로 줄이거나 두 줄로 내린다.

## Elevation & Depth

평평한 것이 기본이다. 구역은 먼저 여백으로 나누고, 그다음 연한 면(paper-soft)으로 묶는다. 테두리는 입력칸·외곽선 버튼·선택 표시처럼 꼭 필요한 곳에만 쓴다(2026-12-01, '빽빽하다'는 피드백 이후). Material 3의 표면 틴트(`surfaceTint`)는 꺼 두어 카드와 앱바가 흰색 그대로 남는다. 그림자는 화면 위에 떠 있는 두 가지에만 쓴다.

### Shadow Vocabulary
- **말풍선 그림자** (`0 3px 10px rgba(40,50,100,0.10)`): 까냥 말풍선. 파랑 기운이 도는 아주 옅은 그림자.
- **떠 있는 패널 그림자** (`0 8px 24px rgba(0,0,0,0.20)`): 까냥이 화면 가운데에 띄우는 흰 패널(24px 모서리, `mascot.dart`).

### Named Rules
**The Flat Paper Rule.** 카드, 타일, 버튼, 입력칸에는 그림자를 넣지 않는다. 떠 있지 않은 것은 종이처럼 평평하게 둔다.

## Shapes

부드럽게 둥근 사각형만 쓴다. 크기가 클수록 모서리도 커진다.

- 4px: 체크박스.
- 12px: 스낵바, 요일 선택 칸, 메뉴 버튼, 칩.
- 14px: 주요 버튼, 외곽선 버튼, 입력칸, 홈의 작은 면(통계 막대, 운동 줄).
- 16px: 가장 흔한 모서리. 목록 면과 보조 카드.
- 20px: 카드(`InfoCard`), 마이페이지 묶음 카드, 다이얼로그.
- 24px: 하단 시트 윗모서리, 까냥이 띄우는 흰 패널.
- 원: 프로필 사진, 운동 순서 번호, 불꽃·무빗 같은 아이템 자리.

테두리는 1px 헤어라인 하나다. 2px 이상의 색 띠 테두리는 쓰지 않는다.

## Components

### Buttons
부드럽고 단정하다. 누를 것이 무엇인지 한 번에 알 수 있게, 채운 파랑은 화면당 하나만.
- **Shape:** 둥근 사각형(14px).
- **Primary** (`ReferenceButton`): 무비드 블루 채움, 흰 글자 15px Medium, 높이 54px, 가로 꽉 채움. 비활성은 같은 파랑 40% 투명도. 진행 중에는 글자 대신 흰 원형 진행 표시.
- **Outline** (`ReferenceOutlineButton`): 흰 면, 헤어라인 테두리, 파랑 글자, 높이 50px. 두 번째 선택지와 "기록 보기"처럼 덜 급한 행동.
- **Icon:** `ReferenceButton`·`ReferenceOutlineButton`은 `icon`(20px)을 글자 앞에 붙일 수 있다(예: 결과지 촬영).
- **Compact** (`CompactButton`, `ui/core/widgets/compact_button.dart`): 카드·줄 안의 작은 행동과 필터. 높이 40px(터치 영역 48), 모서리 12px, 14px Medium, 좌우 16px. `filled`(무비드 블루, 카드의 교환·구매·사용), `outline`(흰 면 + 헤어라인 + 잉크 글자, 필터·사용 처리·다시 시도), `soft`(paper-soft 면). 아이콘은 18px.
- **Text Button:** 파랑 글자 14px Medium, 최소 터치 영역 44×44px. "보기", "전체 보기" 같은 가벼운 링크형 행동.
- **고르는 기준:** 화면의 주요 행동은 가로 꽉 찬 Primary, 같은 화면의 두 번째 행동은 Outline을 그 아래에 쌓는다(나란히 두지 않음, 높이가 54/50으로 다르다). 카드·줄 안에서는 Compact. 테마에 없는 `FilledButton`·`OutlinedButton`을 화면에서 직접 꾸며 쓰지 않는다. 테마의 `outlinedButtonTheme`은 남은 OutlinedButton도 헤어라인 테두리·14px 모서리·파랑 글자로 맞춘다.
- **확인창 버튼** (`DialogActions` / `DialogChoice`, `ui/core/widgets/dialog_actions.dart`): 모든 확인창·시트의 확인/취소 버튼은 이 위젯만 쓴다. 높이 48px, 모서리 12px, 14px Medium. 두 개면 같은 너비로 나란히(왼쪽 보조: paper-soft 면 + 잉크 글자, 오른쪽 실행: 무비드 블루 면 + 흰 글자). 하나면 가로 꽉 찬 실행 버튼, 세 개 이상이면 세로로 쌓고 실행 버튼을 맨 위에 둔다. 실행 버튼이 시그널 레드인 것은 차단·버리기뿐이고 삭제 확인은 무비드 블루다. 확인창 자체는 테마(`dialogTheme`)가 흰 면, 20px 모서리, 제목 18px Medium, 좌우·아래 여백 24px로 맞춘다.

### Chips
- **Style:** `ChoiceChip`에 `selectedColor: AppColors.primarySoft`(블루 미스트)를 지정한다. 선택 안 됨은 흰 면과 헤어라인 테두리. 지정하지 않으면 테마가 만든 보랏빛 면이 나오므로 반드시 지정한다.
- **Use:** 날짜(식단), 기간(운동 통계), 자세 항목(교정 운동) 같은 한 줄 필터.

### Cards / Containers
- **Corner Style:** 20px.
- **Background:** paper-soft(`AppColors.soft`, #F5F6FA). 화면의 유일한 강조 카드만 홈 틴트(#EEF1FD).
- **Shadow Strategy:** 없음(The Flat Paper Rule).
- **Border:** 없음. 고정 글(`pinned`)처럼 상태를 알려야 할 때만 테두리.
- **Internal Padding:** 16px. 여러 줄이 든 카드는 줄 사이에 좌우 16px 들여 쓴 헤어라인 구분선(`InfoCard`, 마이페이지 `_card`).
- **비활성 버튼:** 헤어라인 회색 면(#E7E9F0) + 슬레이트 글자. 묽은 파랑으로 두지 않는다(활성처럼 보임). 저장 중(`busy`)은 파랑 유지.

### Inputs / Fields
- **Style:** 흰 면, 헤어라인 테두리, 14px 모서리, 안쪽 16px, 14px 본문 글자, 슬레이트 힌트.
- **Focus:** 테두리가 무비드 블루로 바뀐다.
- **Error:** 시그널 레드 문구를 입력칸 바로 아래에 둔다. 하단 버튼 위치는 움직이지 않는다.

### Navigation
- **Bottom nav** (`AppBottomNav`): 흰 바탕, 위쪽 헤어라인, 높이 84px, 홈·분석·기록·인공지능 코치·커뮤니티 5개. 선택된 항목은 파랑 아이콘과 글자, 나머지는 슬레이트.
- **App bar** (`ManagementPage`): 흰 바탕, 가운데 정렬 제목(20px Medium), 왼쪽 뒤로 화살표. 그림자와 틴트 없음.
- **뒤로가기:** 모든 화면에서 화살표(`Icons.arrow_back_rounded`, 피그마 화면은 같은 모양의 SVG)를 쓴다. 테마의 `actionIconTheme.backButtonIconBuilder`가 기본 뒤로가기도 화살표로 그린다(iOS 기본 꺾쇠 `<` 대신, 2026-12-01 사용자 결정). 꺾쇠는 '이전 주/이전 달' 같은 이동 버튼에만 쓴다. 하단 탭의 첫 화면(홈·분석·기록·AI 코치·커뮤니티)은 돌아갈 곳이 없으므로 뒤로가기를 두지 않는다(`ManagementPage(showBack: false)`).
- **Sheets:** 흰 면, 윗모서리 24px, 헤어라인 색 손잡이(36×4px).

### 까냥 말풍선 (Signature)
고양이 코치 일러스트(숨 쉬듯 천천히 움직이는 `Breathe` 애니메이션) 오른쪽에 흰 말풍선이 붙는다. 말풍선만 옅은 그림자를 가진다. 홈, 상점, 빈 화면처럼 사용자에게 말을 거는 자리에 쓰고, 문구는 `kkanyang_lines.dart`의 상황별 문구 묶음에서 고른다.

### 홈 (Signature)
- **헤더:** 13px 슬레이트 날짜 줄 오른쪽에 paper-soft 알약(StadiumBorder, 테두리 없음, 최소 44px)들: 불꽃 + 연속 일수, 무빗 동전 + 잔액(상점), 프로필 + "내 정보". 숫자는 잉크 15px Medium, 값이 0이면 슬레이트, "내 정보"는 슬레이트. 아래에 인사 제목(22px Medium, 최대 2줄). 동작 없는 알림 버튼은 두지 않는다.
- **요일 타일:** 7칸, 칸 사이 6px, 12px 모서리. 기본은 면 없이 글자만, 선택만 무비드 블루에 흰 글자. 요일·날짜·상태 표시(오늘/휴식/점/체크).
- **오늘 루틴 카드:** 홈의 유일한 강조. 홈 틴트 면, 테두리 없음, 20px 모서리. 제목 → 종목 줄 → 주요 버튼(운동 시작) 순서. 추천 루틴 빈 상태도 같은 카드 안에 그리고, 두 번째 행동(직접 일정 만들기)은 가운데 글자 링크로 둔다. 인사말과 같은 말을 카드 설명으로 반복하지 않는다(첫 분석 전 안내만 예외).
- **정보 타일 2개** (`HomeInfoTile`): paper-soft 면, 테두리 없음, 16px 모서리, 안쪽 14px. 가로 배치: 슬레이트 아이콘 20px | 제목 15px Medium / 값 13px. 값은 서버의 실제 데이터(오늘 식단 kcal, 개선 필요 자세 수)만 보여 주고, 없으면 행동 안내("식단 만들기", "자세별 스트레칭")를 쓴다. 개선 필요 수만 시그널 레드.
- **구역 제목:** 루틴 카드 제목(21px)만 크게, 미션·운동 기록 등 나머지 구역 제목은 16px Medium. 구역 사이는 회색 띠 없이 여백(28px)으로만 나눈다.
- **미션:** 카드 없이 여백으로 구분. 제목 + n/3, 진행 막대, 남은 일수 한 줄. n이 0이면 숫자는 슬레이트, 1 이상부터 무비드 블루.
- **까냥 말풍선:** 연속 기록·오늘 완료·서버 오류처럼 새 소식이 있을 때만 보인다. 일정 없음·운동 예정·휴식일에는 숨긴다(인사말과 반복되므로).
- **운동 기록:** 회색 띠 없음. '자유 운동 시작'은 왼쪽 끝을 위 글자에 맞춘 아이콘 글자 링크(최소 44px). 지급하지 않는 보상을 문구로 약속하지 않는다.

### 아이템 그림
불꽃(연속 운동), 무빗 동전, 쿠폰, 가방, 메달, 방패 PNG(`assets/items/`, `ItemImage`). 보상과 수치 옆에만 쓰고 일반 아이콘 대신 쓰지 않는다.

## Do's and Don'ts

### Do:
- **Do** 강조는 무비드 블루 하나로 하고, 넓은 면에는 블루 미스트·홈 틴트처럼 묽은 파랑이나 paper-soft를 쓴다.
- **Do** 카드는 paper-soft 면 + 둥근 모서리(16~20px), 테두리 없음. 입력칸만 흰 면 + 1px 헤어라인.
- **Do** 값이 0인 숫자는 슬레이트로 낮추거나 안내 문장으로 바꾼다(예: '이번 달은 아직 완료한 운동이 없어요.').
- **Do** 글자는 `ReferenceStyle.text(크기, 줄높이)`로, Regular와 Medium 두 굵기만 쓴다.
- **Do** 아이콘은 Material rounded/outlined 아이콘과 프로젝트 SVG(연필·프로필)로 그린다. 연필 아이콘의 선은 실제 2px로 맞춘다.
- **Do** 삭제 메뉴와 삭제 확인 버튼은 무비드 블루로, 취소는 중립색으로 둔다.
- **Do** 입력 오류는 해당 칸 바로 아래에 두고 하단 주요 버튼을 밀어내지 않는다.
- **Do** 1.3배 큰 글꼴과 320px 폭에서 넘치지 않는지 확인한다.

### Don't:
- **Don't** 확인창에 기본 `TextButton`만 오른쪽에 몰아 두거나, 화면용 큰 버튼(54px)을 확인창에 넣지 않는다. `DialogActions`를 쓴다.
- **Don't** 두 번째 강조색이나 그라데이션 글자를 쓰지 않는다.
- **Don't** 카드·타일·버튼에 그림자를 넣지 않는다. 그림자는 말풍선과 떠 있는 패널에만 쓴다.
- **Don't** 2px 이상의 색 띠 테두리(왼쪽 강조선 등)를 쓰지 않는다.
- **Don't** 이모지를 아이콘 대신 쓰지 않는다. 아이템 그림은 보상 자리에만 쓴다.
- **Don't** Bold나 Light 굵기, 11px보다 작은 글자를 쓰지 않는다.
- **Don't** 홈에 '이번 주/오늘로' 같은 조작이나 제거한 날짜 문구를 다시 넣지 않는다.
- **Don't** 화면 폭을 520px보다 넓게 펼치지 않는다.
- **Don't** 테두리 카드 안에 테두리 버튼을 넣지 않는다(테두리 안의 테두리).
- **Don't** 한 화면에 가로 꽉 찬 Primary 버튼을 두 개 이상 두지 않는다.
