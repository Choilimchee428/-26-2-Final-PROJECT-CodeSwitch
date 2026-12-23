# server — json-server (GET · POST · PATCH)

CodeSwitch의 데이터 서버입니다. json-server **0.17.4**로 리소스 두 개를 읽고 씁니다.

| 리소스 | 읽기 | 쓰기 | 쓰는 화면 |
|---|---|---|---|
| `/combos` 조합 카드 | GET (화면 1 · 4) | POST 새 카드(화면 3), PATCH 수정 · 고정(화면 2 · 3) | 목록 · 변환 · 폼 · 비교 |
| `/history` 기록 | GET 최근순(화면 5) | POST "기록에 저장"을 누를 때만(화면 2) | 변환 · 기록 |

```bash
cd server
npm i            # 처음 한 번 (node_modules/는 git에 올리지 않음)
npm run mock     # http://localhost:3000/combos
```

설치 없이 바로: `npx json-server@0.17.4 --watch db.json --port 3000 --host 0.0.0.0`
(버전을 꼭 붙이세요. 1.x는 id를 문자로 만들고 옵션이 다릅니다. 앱은 둘 다 읽긴 합니다.)

| 명령 | 하는 일 |
|---|---|
| `npm run mock` | 서버 켜기 (`--host 0.0.0.0`: 같은 Wi-Fi 실기기 접속 허용) |
| `npm run mock:slow` | 모든 응답 2초 지연 → 로딩 상태 확인 |
| `npm run reset` | `db.json`을 처음 상태(`db.seed.json`)로 되돌리기 |

확인:

```bash
curl http://localhost:3000/combos
curl -X POST http://localhost:3000/combos -H 'Content-Type: application/json' \
  -d '{"scene":"동아리 단톡","relation":"동기","lang":"ko","formality":1,"glossary":"","pinned":false}'
curl -X PATCH http://localhost:3000/combos/4 -H 'Content-Type: application/json' -d '{"pinned":true}'
curl 'http://localhost:3000/history?_sort=createdAt&_order=desc'
```

- 앱에서 저장하면 `db.json` 파일이 **실제로 바뀝니다.** 커밋 전에 `npm run reset`으로 되돌릴지 정하세요.
- 앱 주소 설정은 `lib/config.dart` 한 곳에서 합니다(에뮬레이터 `10.0.2.2`, 실기기 PC IP).
- 실제 개인정보(이름·전화·학번)는 `db.json`에 넣지 않습니다. 기록(`/history`)에는 사용자가 직접 저장을 누른 문장만 들어갑니다.
