# CodeSwitch — 장면 × 관계를 기억하는 AI 말투 번역기

> GAI3008-01 응용모바일프로그래밍 기말 프로젝트 · Flutter · Provider · json-server
> 발표 영상(6분): https://youtu.be/mDUUXdI--0Y · 태그 `v2.0` · 과정 기록: 이 저장소 커밋 + [docs/progress.md](docs/progress.md) + 중간고사 저장소 https://github.com/Choilimchee428/Klook-ClearTrip-v2-
> [GAI3008 기말 시작 템플릿](https://github.com/hongsw/gai3008-final-starter)에서 출발했습니다. 템플릿의 단계별 가이드는 [docs/guide/](docs/guide/README.md)에 그대로 있습니다.

목차: [1 앱 소개](#1-앱-소개) · [2 문제와 목적](#2-문제와-목적) · [3 사용 기술](#3-사용-기술) · [4 설계와 구현](#4-설계와-구현) · [5 검증과 고찰](#5-검증과-고찰) · [6 실행 방법](#6-실행-방법) · [7 참고 자료와 AI 사용 기록](#7-참고-자료와-ai-사용-기록)

---

## 1. 앱 소개

**CodeSwitch**는 "누구에게, 어떤 자리에서" 말하는지를 **조합 카드**로 저장해 두고, 보내기 직전의 문장을 그 카드의 말투로 바꿔 주는 앱입니다. 조합 카드는 장면(FSU 단톡방, 수업 메일, 클라이언트 Slack) × 관계(후배, 교수님, 클라이언트) × 결과 언어(한 · 영 · 중) × 말투(아주 편하게 ~ 아주 격식)입니다. 한 문장을 넣으면 고정한 세 카드의 말투로 한꺼번에 바꿔 나란히 보여 주고, 결과마다 "왜 이렇게 말하나"를 문화 메모로 알려 줍니다. 이름은 여러 언어를 쓰는 사람이 상황에 따라 언어와 말투를 바꾸는 현상(code-switching)에서 왔습니다.

| 목록 | 변환 | 한 문장 비교 |
|---|---|---|
| <img src="docs/screenshots/cs_01_list.png" width="240"> | <img src="docs/screenshots/cs_02_translate.png" width="240"> | <img src="docs/screenshots/cs_03_compare.png" width="240"> |

가상 스토어 페이지: [docs/store.md](docs/store.md) · <img src="docs/screenshots/store_page.png" width="720">

## 2. 문제와 목적

- **누구의 어떤 순간**: 한국에서 한국어 · 영어 · 중국어를 매일 섞어 쓰는 외국인 유학생 · 인턴이, **같은 내용을 보내기 직전에 상대에 따라 다시 써야 할 때**. 후배 단톡은 반말, 교수님은 격식 메일, 클라이언트는 짧은 비즈니스 영어가 필요하다.
- **근거 (고객 여정의 최저점)**: "보내기 직전 말투 확인" 단계에서 번역 → 말투 의심 → 고치기 → 다른 번역기로 재확인을 되풀이한다(자기 관찰, 감정 −2). 일반 번역기는 상대와 장면을 모르고, 매번 맥락을 다시 적어야 한다. 영어 "wait"만으로는 "기다려요"와 "기다려" 중 무엇인지 정할 수 없듯이, 말투를 정하는 것은 문장이 아니라 관계와 장면이다.
- **목적 (한 문장)**: 여러 언어로 생활하는 사람이 메시지를 보내기 직전에, 상대와 장면에 맞는 원어민 말투의 문장을 탭 3번 안에 얻게 한다.
- **이뤘는지 판단하는 기준**
  1. 앱 실행 → 결과 복사까지 탭 3번 이하 (카드 → 바꾸기 → 복사, 문장 입력은 빼고 센다)
  2. 사용자 2~3명이 일반 번역기 결과보다 CodeSwitch 결과를 "이 상황에 더 자연스럽다"고 고른다 → [5장](#5-검증과-고찰)

**다른 번역기와 무엇이 다른가**

| 이미 있는 것 | 이미 하는 일 | CodeSwitch가 다른 점 |
|---|---|---|
| Google 번역 (Gemini) | 여러 표현과 뉘앙스 설명 | 매번 처음부터 판단하고, 내가 누구에게 말하는지 기억하지 않는다 |
| ChatGPT Translate | 프리셋으로 말투 · 대상 조절 | 프리셋이 일반적이고, 내 집단과 관계가 없다 |
| DeepL Write | 같은 언어 다듬기, 기업용 스타일 규칙 | 규칙이 기업 브랜드용이다. 한 사람의 여러 정체성을 다루지 않는다 |
| Papago | 높임말 켜기 · 끄기 | 두 단계뿐이고, 상대가 선배인지 교수님인지 모른다 |
| **CodeSwitch** | 장면 × 관계 카드를 저장해 다시 쓰고, 한 문장을 세 말투로 나란히 비교하고, 같은 언어 다듬기 · 용어집 · 문화 메모를 준다 | |

## 3. 사용 기술

| 기술 | 어디에 | 무엇을 하나 |
|---|---|---|
| Future · async/await | `lib/data/codeswitch_repository.dart`, `lib/data/translation_service.dart`, `combo_form_screen.dart` `_submit` | 서버 응답 · AI 변환을 기다리는 동안 앱이 멈추지 않는다. 저장 중에는 버튼이 "저장 중…" |
| Stateless · Stateful 구분 | 목록 · 타일(Stateless), 변환 · 폼 · 비교 · 기록 · 결과 카드(Stateful) | 각 클래스 위 주석에 "왜 이 종류인지" 한 줄. 앱 전체가 보는 값은 Provider, 한 화면만 쓰는 값은 setState |
| Form · 입력 검증 | `lib/screens/combo_form_screen.dart` | 장면 2~20자, 관계 · 언어 필수, 용어집 100자, **같은 장면 · 관계 · 언어 중복 금지** |
| FutureBuilder 4상태 | 화면 1 · 2 · 4 · 5 | 로딩 · 오류(다시 시도) · 빈(다음 행동 안내) · 데이터를 모두 보여 준다 |
| **Provider** (ChangeNotifier) | `lib/viewmodels/combo_view_model.dart` | 고정 상태를 목록 · 변환 · 비교가 같이 본다. 화면은 읽기만, 바꾸기는 ViewModel 메서드로 |
| **json-server** 0.17.4 | `server/`, `HttpCodeSwitchRepository` | `/combos` GET · POST · PATCH, `/history` GET · POST |
| 애니메이션 + Reduce Motion | `lib/widgets/motion.dart`, 목록 · 변환의 `Hero` | 맥락을 잇는 전환 1개, 동작 줄이기면 즉시 전환 |
| 테스트 | `test/` (위젯 테스트 + 가짜 Repository) | 4상태, 고정 공유 · 한도, 폼 검증 · 중복, 변환 · 기록 저장, 비교, 기록, JSON 처리 |

패키지는 템플릿과 같이 `provider`, `http` 두 개만 씁니다.

## 4. 설계와 구현

### 시스템 아키텍처

화면은 서버도 AI도 모릅니다. 화면 → ViewModel → (Repository · TranslationService) 3층이고, 아래층은 실제 · 데모 · 테스트용으로 바꿔 끼웁니다.

```mermaid
flowchart TB
    subgraph View["화면 (View)"]
        S1["1 ComboListScreen<br/>목록"]
        S2["2 TranslateScreen<br/>변환"]
        S3["3 ComboFormScreen<br/>폼"]
        S4["4 CompareScreen<br/>한 문장 비교"]
        S5["5 HistoryScreen<br/>기록"]
    end
    VM["ComboViewModel<br/>ChangeNotifier · Provider<br/>combosFuture · 고정 Set · 공유 상태"]
    subgraph Data["데이터"]
        REPO["CodeSwitchRepository<br/>(약속)"]
        HTTP["HttpCodeSwitchRepository"]
        MEM["MemoryRepository<br/>데모 사이트"]
        FAKE["FakeRepository<br/>테스트"]
        TS["TranslationService<br/>(약속)"]
        MOCK["MockTranslationService<br/>미리 준비한 답"]
        AIP["HttpTranslationService<br/>AI 프록시 (선택)"]
    end
    JS[("json-server<br/>/combos · /history")]
    View -- "watch로 읽기 · 메서드 호출" --> VM
    VM --> REPO
    VM --> TS
    REPO -.-> HTTP
    REPO -.-> MEM
    REPO -.-> FAKE
    HTTP --> JS
    TS -.-> MOCK
    TS -.-> AIP
```

### 데이터 흐름 뷰

| 단계 | 무엇이 | 어디서 |
|---|---|---|
| 가져오기 | `GET /combos` → JSON 배열 | `HttpCodeSwitchRepository.fetchCombos` |
| 정리 | `Combo.fromJson`: 형식이 틀린 항목은 버리고, 숫자 · 문자 id를 문자열로, 말투는 0~4로. 서버의 `pinned` 값으로 고정 Set을 맞춘다 | `combo.dart`, `ComboViewModel._fetchWithDemo` |
| 보여 주기 | 목록 FutureBuilder 4상태, 카드 요약 "후배 · 한국어 · 아주 편하게" | 화면 1 |
| 가공 · 쓰기 | 입력 문장 + 카드 → AI 변환(결과 · 문화 메모 · 다른 말투). 새 카드 `POST`, 수정 · 고정 `PATCH`, "기록에 저장" `POST /history` | 화면 2 · 3 · 4 |
| 공유 | 고정을 바꾸면 `notifyListeners()` 한 번으로 목록 핀 · 숫자, 변환 화면 핀, 비교 화면 카드가 같이 바뀐다 | `ComboViewModel.togglePinned` |

### 화면 5개 흐름

| # | 화면 | 동작 | 들어가는 길 |
|---|---|---|---|
| 1 | 조합 카드 목록 | GET · 4상태 · 고정 | 앱 시작 |
| 2 | 변환 | AI 변환 4상태 · 복사 · 기록 저장 · 고정 | 목록에서 카드 누름 |
| 3 | 조합 카드 추가 · 수정 | Form 검증 · POST · PATCH | 목록 + 버튼, 변환 화면 연필 |
| 4 | 한 문장 비교 | 고정 3장 동시 변환 | 목록 위 핀 숫자 칩, ☰ |
| 5 | 기록 | GET 최근순 · 다시 복사 | ☰ |

5개 모두 실제로 동작합니다. ☰ 메뉴에서 모든 화면으로 갈 수 있고, 데모 상태(정상 · 느리게 · 오류 · 빈), 다크패턴 예시, 움직임 줄이기를 켤 수 있습니다.

### 애니메이션 1개 — 왜 움직이나

목록에서 누른 카드의 관계 아이콘이 변환 화면 위쪽 큰 아이콘으로 이어집니다(`Hero`). **맥락을 잇기** 위해서입니다: "방금 고른 그 카드의 말투로 바꾸는 중"임을 보여 줍니다. 기기의 동작 줄이기(`MediaQuery.disableAnimations`)나 ☰ → 움직임 줄이기를 켜면 전환 시간이 0이 되어 바로 바뀝니다.

### AI 기능

- 입력: 문장 + 카드(장면 · 관계 · 언어 · 말투 · 용어집) / 출력: 바로 보낼 문장 + 문화 메모 + 다른 말투 후보
- 입력 언어와 결과 언어가 같으면 번역 대신 **같은 언어 말투 다듬기**로 바뀝니다 (모드 버튼 없음)
- 지금은 **mock**입니다: 두 가지 뜻(회의 불참 사과 · 도와줘서 고마움) × 한 · 영 · 중 × 말투 단계별로 미리 준비한 답을 2초 로딩 뒤 보여 주고, 카드 아래에 "AI 생성 예시 · 미리 준비한 답"이라고 표시합니다. 준비되지 않은 문장은 오류 상태로 알려 주고 예문을 안내합니다
- 실제 AI는 `--dart-define=AI_ENDPOINT=...`로 프록시 서버를 부르는 `HttpTranslationService`로 바꿔 끼울 수 있게만 열어 두었습니다. API 키는 앱 · 저장소에 넣지 않습니다

## 5. 검증과 고찰

### 자동 테스트

`flutter analyze && flutter test && flutter build web` → analyze 0 issue · test 20개 모두 통과 · build web 성공. 처음 돌렸을 때 기록 저장 테스트 1개가 실패했다(버튼이 테스트 화면 800×600 밖). 스크롤 뒤 화면 갱신을 기다리게 고쳐 통과시켰다.

### 실기기

- 기기: iPhone (iOS, Safari에서 홈 화면에 추가한 웹 앱)
- 방식: Mac에 Xcode가 없어 iOS 네이티브 설치 대신, Flutter 웹 릴리스 빌드를 같은 Wi-Fi로 iPhone Safari에서 열고 **홈 화면에 추가**해 앱처럼 실행했다. json-server는 Mac에서 `--host 0.0.0.0`으로 띄우고 `--dart-define=API_BASE=http://<Mac IP>:3000`으로 연결했다.
- 실기기에서 찾은 문제: "请你发一下通知谢谢"처럼 '谢' 한 글자만 겹치는 문장에 mock이 엉뚱한 감사 답을 냈다 → 주제어와 의도어가 함께 있을 때만 준비된 답을 쓰고, 아니면 예문을 안내하도록 고쳤다 (테스트 추가).
- 설치 사진: <img src="docs/screenshots/device.jpg" width="240">
- 30초 실기기 데모: 06_실기기_데모_영상.mp4 (iPhone 화면 녹화 2분 30초, 발표 영상 CH 08에 2배속으로 포함) (https://youtu.be/mDUUXdI--0Y)

### 사용자 리뷰 (실명 · 학번 · 연락처 금지)

2명 중 2명이 CodeSwitch 쪽을 골랐다. 자세한 기록: [docs/reviews.md](docs/reviews.md)

| 사용자 | 한 줄 리뷰 | 처리 (반영 · 보류 · 안 함) | 이유 |
|---|---|---|---|
| 사용자 A (문화미디어 전공 학우) | 기능이 많은데도 화면이 깔끔하고, 설명이 있어 배우는 느낌도 있어 좋다 | 보류 | 제안: 화면 색을 더 다채롭게. 마감 전에는 기능 안정을 먼저 하고, 다음 버전에서 앱 아이콘 · 스토어 이미지의 색을 화면 테마로 옮길 계획 |
| 사용자 B (직장 동료) | 여러 단톡방에 보내던 메시지를 한 번에 해결해 줘서 업무 효율이 올랐다 | 반영 | 제안: 아래 설명을 내가 입력한 언어로도. → 중국어 · 영어로 입력하면 설명 한 줄을 그 언어로 더 보여 주게 고침 (테스트 추가) |

### 알리기 — 가상 스토어 페이지

이름 · 부제 · 간단한 설명 · 키워드 · 스크린샷 캡션을 공식 글자 수 제한 안에서 썼습니다: [docs/store.md](docs/store.md)

### 다크패턴 비교 — 미리 체크된 선택

☰ → 다크패턴 예시 보기를 켜면 조합 카드 추가 폼에 나쁜 예와 정직한 버전이 나란히 나옵니다. 체크 값은 어디에도 저장 · 전송하지 않습니다.

| | 다크패턴 예시 | 정직한 버전 |
|---|---|---|
| 시작 상태 | 처음부터 체크됨 | 비어 있음 |
| 문구 | 작고 흐린 글씨로 "제휴사 AI 학습을 위한 입력 데이터 활용에 동의" | 무엇이 어디에 저장되는지, 어디에 쓰지 않는지를 같은 크기로 |
| 왜 위험한가 | CodeSwitch에 들어오는 문장은 교수님 메일, 회사 Slack이다. 그냥 저장만 눌러도 남의 AI 학습에 내준다 | 사용자가 고른 것만 일어난다 |

실제 앱은 정직한 버전보다 더 보수적으로, 결과마다 "기록에 저장"을 직접 누를 때만 저장합니다.

### 알려진 한계

- AI는 mock이라 준비된 예문(회의 불참 사과, 감사)만 바뀝니다. 실제 AI를 붙이면 결과가 틀릴 수 있으므로, 원문을 입력칸에 그대로 두고 "보내기 전에 한 번 확인하세요"를 표시합니다
- 입력 언어는 글자 종류(한글 · 한자 · 그 밖)로만 어림합니다. 한국어와 영어를 섞은 문장은 한국어로 봅니다
- json-server는 PC에서 돌므로, 실기기는 같은 Wi-Fi에서 `--dart-define=API_BASE=http://<PC IP>:3000`이 필요합니다
- 일본어 · 프랑스어는 자연스러운지 직접 확인할 수 없어 데모에서 뺐습니다

## 6. 실행 방법

준비물: Flutter 3.44 이상, Node.js 18 이상.

```bash
# 터미널 A — json-server (http://localhost:3000/combos)
cd server && npm i && npm run mock

# 터미널 B — 앱
flutter pub get
flutter run -d chrome                     # 또는 Android 에뮬레이터 · 실기기

# 확인 3종 — 모두 통과하면 커밋
flutter analyze && flutter test && flutter build web
```

| 실행 대상 | 서버 주소 | 바꾸는 법 |
|---|---|---|
| Chrome · macOS · iOS 시뮬레이터 | `http://localhost:3000` | 기본값 |
| Android 에뮬레이터 | `http://10.0.2.2:3000` | 기본값 (자동) |
| 실기기 (같은 Wi-Fi) | `http://<PC IP>:3000` | `--dart-define=API_BASE=http://192.168.0.10:3000` |
| 서버 없이 (데모 모드) | 없음 | `--dart-define=DEMO=true` |
| 실제 AI (선택) | 내 AI 프록시 | `--dart-define=AI_ENDPOINT=https://<프록시>/api/translate` |

발표 데모 순서: 목록 → "수업 메일" 카드 → 예문 칩 `明天的会我可能去不了，抱歉` → 바꾸기 → 복사 · 기록에 저장 → 뒤로 → 핀 숫자 칩 → 한 문장 비교 → 같은 예문 → 한 번에 바꾸기.

데이터를 처음 상태로 되돌리기: `cd server && npm run reset`

## 7. 참고 자료와 AI 사용 기록

**참고 자료**
- Flutter 공식 문서 https://docs.flutter.dev — Hero, FutureBuilder, Form, `MediaQuery.disableAnimations`
- provider https://pub.dev/packages/provider · http https://pub.dev/packages/http
- json-server 0.17.4 https://github.com/typicode/json-server/tree/v0.17.4 (`_sort` · `_order`)
- GAI3008 기말 시작 템플릿 https://github.com/hongsw/gai3008-final-starter — 3층 구조, 4상태 위젯, motionRoute, 다크패턴 비교 카드 틀
- 기말 가이드 https://hongsw.github.io/gai3008-final-starter/guide/

**AI 사용 기록** (커밋마다 마지막 줄 `AI: 도구 / 받아들임 / 고침 / 버림`)

| 도구 | 받아들임 | 고침 | 버림 |
|---|---|---|---|
| Claude | 경쟁 번역기 조사와 차이점 표, 템플릿을 Combo 도메인으로 바꾼 코드 · 테스트 초안, mock 예문(한 · 영 · 중) | 테스트 실패 1개(화면 밖 버튼) 수정 · 실기기에서 찾은 mock 오답 수정 · 사용자 B 리뷰 반영(입력 언어 설명 한 줄) | 커뮤니티 신조어 자동 수집 아이디어(약관 · 개인정보), 일본어 · 프랑스어 데모 |

AI 답과 공식 문서가 다르면 공식 문서를 따랐습니다. 앱 안의 AI 문장에는 모두 "AI 생성" 표시를 붙였습니다.

---

개인정보: 실명 · 학번 · 연락처 · API 키를 코드, `server/db.json`, 커밋, 스크린샷에 넣지 않습니다.
