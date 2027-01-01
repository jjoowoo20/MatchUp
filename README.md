<p align="center"><img src="web/icons/Icon-192.png" width="96" alt="MatchUp 로고"></p>

# MatchUp ⚽

**6개 리그, 선수 3,100여 명의 실제 데이터를 보여주는 축구 정보 앱** (Flutter + Node.js)

프리미어리그 · 챔피언스리그 · 라리가 · 분데스리가 · 세리에 A · K리그1

여러 사이트에 흩어져 있는 축구 데이터를 서버가 모아서 한 화면에 보여준다. 앱, 서버, DB, 배포까지 한 저장소에 들어 있다.

### 👉 [바로 써 보기: matchup-kr.onrender.com](https://matchup-kr.onrender.com)

<sub>무료 서버라 한동안 아무도 안 쓰면 잠든다. 처음 열 때 1분쯤 걸릴 수 있다.</sub>

<p align="center"><img src="docs/screenshots/demo.gif" width="800" alt="선수를 검색해서 선수 화면을 여는 모습"></p>

| 홈 | 선수 정보 |
|:---:|:---:|
| <img src="docs/screenshots/home.jpg" alt="홈 화면"> | <img src="docs/screenshots/player.jpg" alt="선수 정보와 골 세리머니 배경"> |
| **순위** | **일정** |
| <img src="docs/screenshots/standings.jpg" alt="리그 순위"> | <img src="docs/screenshots/fixtures.jpg" alt="경기 일정"> |

<p align="center"><img src="docs/screenshots/club.jpg" width="800" alt="구단 화면과 역사적인 순간"></p>

<p align="center"><img src="docs/screenshots/mobile.jpg" width="260" alt="모바일 크기의 홈"> <img src="docs/screenshots/lineup.jpg" width="430" alt="포메이션과 라인업 (라이트 모드)"></p>

## 주요 기능

- 리그별 경기 일정, 스코어, 순위, 득점·도움 랭킹 (실제 데이터)
- 선수 정보: 대회별 시즌 기록(각 리그 공식 기록, 전체 선수), 클럽·대표팀 경력 연표, 프로필, 수상, 다음/최근 경기
- 선수 검색: 한글, 영어, 초성으로 모든 리그의 선수 찾기
- 구단 정보, 감독, 선수 명단, 포메이션과 주전 라인업
- 라인업에 가장 최근 경기 평점, 그 경기에 안 뛴 선수는 마지막으로 뛴 경기 평점 (K리그는 공식 평점, 나머지 리그와 UEFA 대회는 공식 경기 기록으로 계산, 분데스리가는 골·도움·카드 등 기본 기록만 사용)
- 선수의 골 세리머니, 구단의 역사적인 순간 사진 (화면에 출처 표시)
- 라이트 / 다크 모드, 한국어 / 영어 전환 (구단·선수 이름 포함)
- 로그인, 구단·선수 즐겨찾기 (별을 누르면 노란색으로 채워지고, 다시 누르면 해제)
- 휴대폰과 PC 화면 크기에 맞춰 보이는 웹 앱

## 사용 기술

| | |
|---|---|
| 앱 | Flutter, Dart |
| 서버 | Node.js 24, Express 5, sharp(사진 처리) |
| DB · 로그인 | MySQL(개발), PostgreSQL(온라인), JWT, bcrypt |
| 배포 | Render(서버와 웹 앱), Aiven(PostgreSQL). `main` 에 푸시하면 자동으로 배포 |
| 데이터 | football-data.org, K리그·각 리그·UEFA 공식 페이지, TheSportsDB, Wikidata, Wikipedia |
| 테스트 | flutter_test (23개), node:test (4개) |

## 트러블슈팅

만들면서 막혔던 문제와 해결한 방법을 정리했다. 느린 문제는 느낌으로 고치지 않고, 먼저 시간을 재서 원인을 찾은 다음 고쳤다.

| 문제 | 고치기 전 | 고친 후 |
|---|---|---|
| 검색창에 글자를 칠 때 멈추는 시간 | 0.11~0.25초 | 약 0.01초 |
| 열어 본 탭으로 다시 갈 때 멈추는 시간 | 0.07~0.13초 | 0.005~0.011초 |
| 선수 화면을 처음 여는 시간 | 약 3~4초 | 약 0.3~0.7초 |
| 서버가 막 켜졌을 때 선수 명단을 받는 시간 | 62초 | 0.1초 |
| 목록에 나오는 선수 사진 한 장 크기 (예시) | 199KB | 6KB |

<sub>전부 개발용 PC에서 잰 값이라 기기마다 다를 수 있다.</sub>

### 1. 선수 검색창에 글자를 치면 뚝뚝 끊겼다

**문제**: 검색 기능을 만들었는데, 글자를 칠 때마다 화면이 잠깐씩 멈췄다.

**처음 한 생각**: 선수가 3,100명이 넘으니까 이름을 찾는 계산이 느린 줄 알았다. 실제로 글자를 칠 때마다 모든 선수의 이름을 처음부터 다시 다듬고 있었다. 그래서 명단을 받을 때 한 번만 다듬어 두게 바꿨고, 이름을 찾는 시간은 0.1~0.3초에서 0.005초로 줄었다. 그런데 **써 보니 여전히 끊겼다.**

**진짜 원인**: 글자를 칠 때 화면이 멈추는 시간을 직접 재 봤더니 원인이 두 개 더 있었다.
- 글자 하나를 칠 때마다 검색 결과만이 아니라 화면 전체를 다시 그리고 있었다.
- 앱에 한글 글꼴이 없었다. 그래서 처음 보는 한글이 나올 때마다 인터넷에서 글꼴을 받아 오느라 최대 0.7초를 더 멈췄다.

**해결**: 친 글자는 바로 보여 주고, 결과 목록은 타이핑을 0.18초쯤 멈췄을 때만 그리게 했다. 한글 글꼴은 자주 쓰는 2,350자만 남겨서 앱에 넣었다.

**배운 점**: 느릴 것 같은 곳을 짐작해서 고치면 진짜 원인을 놓칠 수 있다. 먼저 재 봐야 한다.

### 2. 아래쪽 탭을 누를 때마다 렉이 걸렸다

**문제**: 홈, 일정, 순위 같은 탭을 왔다 갔다 하면 살짝씩 끊겼다. 화면은 0.016초 안에 그려야 부드러워 보이는데, 0.07~0.13초씩 멈추고 있었다.

**원인**: 최근에 고친 것 때문인지 보려고 예전 버전도 같이 켜서 재 봤는데, 예전에도 똑같이 느렸다. 탭 하나를 누를 때마다 **안 보이는 화면까지 5개를 전부 다시 만들고** 있었던 게 문제였다.

**해결**: 화면은 처음 열 때 한 번만 만들고, 그다음부터는 만들어 둔 것을 그대로 보여 주게 했다. 선수 랭킹처럼 긴 목록은 화면에 보이는 줄만 그리게 했다.

**남은 점**: 처음 여는 탭은 최대 0.19초에서 0.09초로 줄었지만, 아직 살짝 걸린다.

### 3. 다른 사이트 하나가 막히면 우리 앱까지 느려졌다

**문제**: 선수 화면을 처음 열 때 3~4초나 걸렸다.

**원인**: 선수 화면은 여러 사이트의 정보를 모아서 만든다. 그중 한 곳이 요청이 많다고 막혀 있었는데, 서버가 그 답을 끝까지 기다리고 있었다.

**해결**: 기다리지 않아도 되는 정보로 화면을 먼저 열고, 등번호나 소개처럼 늦게 오는 정보는 나중에 채워 넣게 했다. 이제 한 곳이 막혀도 나머지는 바로 보인다.

### 4. 온라인에 올리려고 했더니 검색이 안 됐다

**문제**: 내 컴퓨터에서는 잘 되는데, 온라인 서버처럼 저장된 자료가 하나도 없는 상태로 켜 보니 선수 명단을 받는 데 62초가 걸렸다. 앱은 30초까지만 기다려서 검색 화면에 오류가 떴다.

**원인**: 무료 서버는 쉬었다가 다시 켜질 때마다 저장해 둔 자료가 사라진다. 그런데 무료 축구 API는 1분에 10번만 부를 수 있어서, 처음부터 다시 받으려면 오래 걸렸다.

**해결**: 선수 명단을 프로젝트 안에 미리 넣어 두고, 켜지면 그걸 먼저 보여 준 다음 뒤에서 새 명단을 받게 했다.

**배운 점**: 내 컴퓨터에서 된다고 온라인에서도 되는 건 아니다. 올리기 전에 똑같은 조건을 만들어서 켜 봐야 한다.

### 5. 쓰려던 무료 DB가 없어졌다

**문제**: 로그인과 즐겨찾기를 MySQL로 만들었는데, 온라인에 올리려고 보니 쓰려던 곳의 무료 MySQL이 없어지고 유료만 남아 있었다.

**해결**: 아직 무료인 PostgreSQL도 쓸 수 있게 바꿨다. 두 DB는 문법이 조금 달라서, 다른 부분을 한 파일(`server/src/db.js`)에 모아 두고 나머지 코드는 거의 그대로 쓰게 했다. 가입, 로그인, 즐겨찾기 추가와 삭제를 두 DB에서 똑같이 시험해서 결과가 같은 것을 확인했다.

### 6. 생일이 같은 다른 선수의 사진이 섞였다

**문제**: 사진과 기록을 여러 사이트에서 가져오는데, 사이트마다 이름을 다르게 적는다(Ødegaard / Odegaard). 처음에는 생일만 비교했더니 생일이 같은 다른 선수가 섞였다.

**해결**: 특수한 글자를 기본 알파벳으로 바꾼 이름과 생년월일이 **둘 다** 맞을 때만 같은 선수로 보게 했다.

### 7. 즐겨찾기를 눌러도 별이 그대로였다

**문제**: 별을 누르면 저장은 되는데 모양이 안 바뀌어서, 눌린 건지 알 수 없었다.

**해결**: 누르자마자 별을 노란색으로 채우고, 저장에 실패하면 원래대로 되돌리게 했다. 선수 화면, 구단 화면, 선수 카드가 같은 별 버튼을 쓰기 때문에 한 곳에서 누르면 다른 곳도 같이 바뀐다. 이 동작은 자동 테스트로도 확인한다.

## 구조

```
Flutter 앱 ──▶ Node.js 서버 ──▶ football-data.org       경기, 순위, 득점, 명단
                           ├──▶ kleague.com            K리그 경기, 순위, 득점, 명단, 사진
                           ├──▶ 각 리그 · UEFA 공식 페이지  이번 시즌 선수 사진, 라인업
                           ├──▶ TheSportsDB            선수 사진, 주발
                           ├──▶ Wikidata · Wikipedia   클럽 경력, 수상, 소개, 사진
                           └──▶ MySQL / PostgreSQL     사용자, 즐겨찾기
```

앱은 우리 서버만 호출한다. API 키는 서버에만 있고, 서버가 응답을 캐시해서 무료 호출 한도를 지킨다. 비밀번호는 bcrypt 로 바꿔서 저장하고, 로그인과 가입은 시도 횟수를 제한한다. 온라인 DB 는 인증서를 확인하는 암호화 연결만 쓴다.

| 폴더 | 내용 |
|---|---|
| `lib/screens`, `lib/widgets` | 화면, 공통 위젯 |
| `lib/core` | 테마, 언어, 리그, 한글 이름 |
| `server/src/routes` | API 주소 |
| `server/src/providers`, `enrichers` | 외부 축구 데이터 연결 |
| `server/data` | 미리 모아 둔 선수 명단·사진 주소·경력, 배경을 지운 사진(`cutouts`) |
| `server/db` | DB 표 (MySQL, PostgreSQL) |
| `server/web` | 온라인 서버가 여는 웹 앱 (`flutter build web` 결과) |
| `test` | 자동 테스트 |

<details>
<summary>서버 API 목록</summary>

| 메서드 | 경로 | 설명 |
|---|---|---|
| GET | `/api/leagues` | 리그 목록 (PL, CL, PD, BL1, SA, KL1) |
| GET | `/api/leagues/:code/standings` | 순위 |
| GET | `/api/leagues/:code/matches?from=&to=` | 기간별 경기 |
| GET | `/api/leagues/:code/scorers?limit=` | 득점·도움 랭킹 |
| GET | `/api/players` | 전체 선수 명단 (검색용) |
| GET | `/api/teams/:id`, `/api/teams/:id/matches` | 구단 정보, 최근 경기 |
| GET | `/api/players/:id?league=&fast=1` | 선수 정보 (`fast=1`: 바로 되는 것만 먼저) |
| GET | `/api/photos/player?name=&dob=&w=` | 선수 사진 (`w`: 줄일 폭, 160 또는 512) |
| POST | `/api/auth/register`, `/api/auth/login` | 가입, 로그인 |
| GET | `/api/auth/me` | 로그인이 아직 유효한지 확인 |
| GET · POST · DELETE | `/api/favorites` | 즐겨찾기 (로그인 필요) |

</details>

## 실행

**1. 서버** (`http://localhost:3000`)

```bash
cd server
npm install
cp .env.example .env
npm run dev
```

`server/.env` 에 채울 값:

| 이름 | 설명 |
|---|---|
| `JWT_SECRET` | 필수. 32자 이상 아무 문자열 |
| `FOOTBALL_API_KEY` | [football-data.org](https://www.football-data.org/client/register) 무료 키. 없으면 프리미어리그 일부 정보만 나옴 |
| `DB_PASSWORD` | 로그인·즐겨찾기를 쓸 때만. 내 컴퓨터의 MySQL 비밀번호. 채운 뒤 `npm run db:init` |

`.env` 는 커밋하지 않는다.

**2. 앱**

```bash
flutter pub get
flutter run
```

**3. 테스트**

```bash
flutter test               # 앱
npm test --prefix server   # 서버
```

실제 폰에서는 PC 주소를 넣는다: `flutter run --dart-define=API_BASE_URL=http://192.168.x.x:3000/api`

<details>
<summary>링크로 공유하기 · 온라인에 올리기</summary>

친구에게 링크로 보여주기: 웹 앱을 빌드(`flutter build web`)하면 서버가 3000번에서 앱까지 함께 연다. 그 상태로 `cloudflared tunnel --url http://localhost:3000` 을 켜면 나오는 주소를 보내면 된다 (PC 가 켜져 있는 동안만, 켤 때마다 주소가 바뀐다)

온라인에 올리기 (Render): 앱을 고쳤으면 `flutter build web` → `cd server && npm run web:copy` 로 `server/web` 을 새로 만들어 커밋한다. Render 에서 New → Blueprint 로 이 저장소를 고르면 `render.yaml` 대로 만들어진다. API 키와 온라인 DB(PostgreSQL 또는 MySQL) 접속 정보(`DB_URL` 주소, `DB_SSL_CA` 인증서)는 Render 화면에서 넣고, 표는 서버가 켜질 때 만들어진다.

</details>

<details>
<summary>데이터 관리 방법</summary>

- **이적 시장이 끝나면**: `server` 에서 `npm run players:build` (선수 사진과 경력 갱신). 새 명단은 `npm run rosters:save` 로 저장소에 남긴다 (온라인 서버가 켜지자마자 쓴다). 이어서 `npm run players:photos` 로 이번 시즌 유니폼 사진을 찾고, `server/scripts/cut-photos.py` 로 배경을 지운다 (공식 사진은 저작권 때문에 저장소에 없고 `.cache` 에만 저장된다)
- **리그 추가**: `server/src/config.js` 의 `ALL_LEAGUES` 와 `lib/core/league.dart` 에 같은 코드를 추가
- **포메이션·라인업**: 최근 5경기의 실제 선발로 만든다. 자료가 3일 이상 지나면 서버를 켤 때 새로 받고, `npm run lineups:build` 로 직접 받을 수도 있다
- **감독·경기장이 바뀌면**: `server/data/clubs.json` 에서 이름(영어, 한국어)과 감독 사진 주소를 수정
- **경력 구단 로고 추가**: `server/data/club-crests.json` 에 `"위키데이터 번호": "로고 주소"`
- **한글 이름 추가**: `lib/core/names_ko.dart`, `lib/core/names_ko_players.dart`

</details>

## 만든 방법

AI 코딩 도구(Claude Code)와 함께 만들었다.

## 데이터 출처

[football-data.org](https://www.football-data.org) · [TheSportsDB](https://www.thesportsdb.com) · [Wikidata](https://www.wikidata.org) · [Wikipedia](https://www.wikipedia.org) · [Wikimedia Commons](https://commons.wikimedia.org)

학습용 프로젝트다. 구단 엠블럼과 선수 사진의 권리는 각 소유자에게 있고, `server/data/cutouts` 의 사진은 위키미디어 커먼스 사진에서 배경을 지우고 자른 것으로, 작가와 라이선스는 [CREDITS.csv](server/data/cutouts/CREDITS.csv) 에 있다. 사진 라이선스는 원본을 따른다.

시연 화면의 선수 사진: beIN SPORTS Türkiye, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) (카드 사진은 배경을 지우고 자름). 한글 글꼴은 Noto Sans KR 의 일부로 [SIL Open Font License](assets/fonts/OFL.txt) 를 따른다.
