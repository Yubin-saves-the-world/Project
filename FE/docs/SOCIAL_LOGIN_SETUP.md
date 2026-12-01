# 구글·카카오 로그인 설정

코드는 준비돼 있다. 아래 값만 넣으면 동작한다. 값은 저장소에 커밋하지 않는다.

## 구글

### 1. Google Cloud 콘솔
1. 앱 ID는 iOS 번들 ID·안드로이드 패키지명 모두 `com.movid.app`(2026-12-01 확정).
2. API 및 서비스 → OAuth 동의 화면: 외부, 테스트 모드. 테스트할 구글 계정을 '테스트 사용자'에 추가.
3. 사용자 인증 정보 → OAuth 클라이언트 ID 만들기
   - **iOS**: 번들 ID 입력. 결과의 클라이언트 ID와 '역방향 클라이언트 ID'(`com.googleusercontent.apps.…`)를 적어 둔다.
   - **웹 애플리케이션**: 이름만 입력. 결과의 클라이언트 ID를 적어 둔다(서버 검증용).
   - **Android**: 패키지명 `com.movid.app` + SHA-1. 앱에 넣을 값은 없다.
     - 개발용(이 Mac의 `~/.android/debug.keystore`) SHA-1: `C9:F8:5A:50:8A:27:83:53:66:1F:52:FD:61:17:F6:13:36:F1:E3:58`
     - 다른 PC에서 빌드하면 그 PC의 디버그 키 SHA-1을 클라이언트에 추가해야 한다. 출시용 키도 따로 추가.
     - 확인 명령(한국어 로케일에서 keytool 오류가 나므로 영어 로케일 지정):
       `keytool -J-Duser.language=en -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android`

### 2. 값 넣는 곳

| 값 | 위치 |
|----|------|
| 웹 클라이언트 ID | `BE/.env` → `GOOGLE_CLIENT_ID=...` (서버가 ID 토큰의 aud를 이 값으로 검증) |
| 웹 클라이언트 ID | 앱 실행 옵션 `--dart-define=GOOGLE_SERVER_CLIENT_ID=...` |
| iOS 클라이언트 ID | 앱 실행 옵션 `--dart-define=GOOGLE_CLIENT_ID=...` |
| iOS 역방향 클라이언트 ID | `FE/ios/Flutter/Secrets.xcconfig` (예시: `Secrets.example.xcconfig` 복사, git 제외됨) |

`GOOGLE_SERVER_CLIENT_ID`가 비어 있으면 앱은 구글 창을 열지 않고 "구글 로그인 설정이 아직 끝나지 않았어요."를 보여 준다.

### 3. 적용
- 서버: `.env` 수정 후 서버 재시작.
- 앱: `Secrets.xcconfig`는 네이티브 설정이므로 핫 리스타트가 아니라 **다시 빌드**해야 한다.

```
flutter run -d <시뮬레이터> \
  --dart-define=API_BASE_URL=http://localhost:8080 \
  --dart-define=GOOGLE_CLIENT_ID=<iOS 클라이언트 ID> \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=<웹 클라이언트 ID>
```

## 카카오
1. Kakao Developers에서 앱 등록 → 플랫폼 iOS에 번들 ID 등록, 카카오 로그인 활성화, 동의항목에 이메일(선택)·닉네임.
2. 네이티브 앱 키 → `Secrets.xcconfig`의 `KAKAO_NATIVE_APP_KEY`와 `--dart-define=KAKAO_NATIVE_APP_KEY=...` 둘 다.
3. REST API 키 → `BE/.env`의 `KAKAO_REST_API_KEY` (현재 서버는 액세스 토큰으로 사용자 정보를 조회하므로 필수는 아님).

## 계정 연결 규칙(서버)
- 같은 구글/카카오 계정이면 같은 회원.
- 처음 들어온 소셜 계정은 **제공자가 인증한 이메일**이 기존 회원 이메일과 같을 때만 그 회원에 연결한다. 인증되지 않은 이메일은 연결에도 저장에도 쓰지 않는다(남의 계정 가로채기 방지).
- 이메일은 소문자로 저장·비교한다.
