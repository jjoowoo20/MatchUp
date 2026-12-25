# MatchUp ⚽

**6개 리그, 선수 3,100여 명의 실제 데이터를 보여주는 축구 정보 앱** (Flutter + Node.js + MySQL)

프리미어리그 · 챔피언스리그 · 라리가 · 분데스리가 · 세리에 A · K리그1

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
- 로그인, 즐겨찾기

## 사용 기술

| | |
|---|---|
| 앱 | Flutter, Dart |
| 서버 | Node.js, Express 5, sharp(사진 처리) |
| DB · 로그인 | MySQL(개발), PostgreSQL(온라인), JWT, bcrypt |
| 데이터 | football-data.org, K리그·각 리그·UEFA 공식 페이지, TheSportsDB, Wikidata, Wikipedia |
| 테스트 | flutter_test |

## 해결한 문제

시간은 모두 개발용 PC에서 잰 값이다.

**1. 선수 검색에서 글자를 칠 때마다 화면이 끊겼다**

- 원인: 글자마다 화면 전체를 다시 그렸고(0.11~0.25초), 선수 3,100여 명의 이름을 매번 새로 다듬었다(0.1~0.3초). 앱에 한글 글꼴이 없어서 처음 보는 글자가 나올 때마다 글꼴을 받아 오느라 최대 0.7초를 더 멈췄다.
- 해결: 이름은 명단을 받을 때 한 번만 다듬고, 결과 목록은 입력이 잠깐 멈췄을 때만 그린다. 자주 쓰는 한글 2,350자만 남긴 글꼴을 앱에 넣었다.
- 결과: 친 글자를 그리는 시간 약 0.01초, 이름 찾기 약 0.005초. 찾는 결과는 전과 같은지 전체 선수 이름으로 비교했다.

**2. 외부 사이트 하나가 막히면 선수 화면이 3~4초씩 늦게 열렸다**

- 원인: 선수 화면은 여러 곳의 데이터를 모아서 만드는데, 가장 느린 곳을 끝까지 기다렸다.
- 해결: 바로 되는 정보로 화면을 먼저 열고, 늦는 정보(등번호, 소개 등)는 뒤에서 받아 채운다.
- 결과: 처음 여는 선수 화면이 약 0.3~0.7초.

**3. 무료 축구 API는 1분에 10번만 부를 수 있다**

- 해결: 앱은 우리 서버만 부르고, 서버가 응답을 메모리와 디스크에 저장해 다시 쓴다. 오래된 값은 먼저 보여주고 뒤에서 새로 받는다. 경기가 진행 중일 때만 자주 갱신한다.

**4. 사이트마다 선수 이름이 다르고, 이름이 같은 선수도 많다**

- 해결: 악센트와 표기 차이를 없앤 이름에 생년월일까지 비교해서 같은 사람인지 확인한다.

**5. 작은 사진 자리에도 큰 원본을 받았다**

- 해결: 서버가 쓰이는 크기에 맞춰 사진을 줄여 저장하고, 앱 파일과 JSON은 압축해서 보낸다.
- 결과: 목록 사진 한 장 199KB → 6KB(예시 한 장), 앱 파일 3.4MB → 1MB.

## 구조

```
Flutter 앱 ──▶ Node.js 서버 ──▶ football-data.org       경기, 순위, 득점, 명단
                           ├──▶ kleague.com            K리그 경기, 순위, 득점, 명단, 사진
                           ├──▶ 각 리그 · UEFA 공식 페이지  이번 시즌 선수 사진, 라인업
                           ├──▶ TheSportsDB            선수 사진, 주발
                           ├──▶ Wikidata · Wikipedia   클럽 경력, 수상, 소개, 사진
                           └──▶ MySQL                  사용자, 즐겨찾기
```

앱은 우리 서버만 호출한다. API 키는 서버에만 있고, 서버가 응답을 캐시해서 무료 호출 한도를 지킨다.

| 폴더 | 내용 |
|---|---|
| `lib/screens`, `lib/widgets` | 화면, 공통 위젯 |
| `lib/core` | 테마, 언어, 리그, 한글 이름 |
| `server/src/routes` | API 주소 |
| `server/src/providers`, `enrichers` | 외부 축구 데이터 연결 |
| `server/data` | 미리 모아 둔 선수 사진 주소와 경력, 배경을 지운 사진(`cutouts`) |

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
| GET | `/api/players/:id?league=` | 선수 정보 |
| GET | `/api/photos/player?name=&dob=` | 선수 사진 |
| POST | `/api/auth/register`, `/api/auth/login` | 가입, 로그인 |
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
| `DB_PASSWORD` | 로그인·즐겨찾기를 쓸 때만. 채운 뒤 `npm run db:init` |

`.env` 는 커밋하지 않는다.

**2. 앱**

```bash
flutter pub get
flutter run
```

실제 폰에서는 PC 주소를 넣는다: `flutter run --dart-define=API_BASE_URL=http://192.168.x.x:3000/api`

<details>
<summary>링크로 공유하기 · 온라인에 올리기</summary>

친구에게 링크로 보여주기: 웹 앱을 빌드(`flutter build web`)하면 서버가 3000번에서 앱까지 함께 연다. 그 상태로 `cloudflared tunnel --url http://localhost:3000` 을 켜면 나오는 주소를 보내면 된다 (PC 가 켜져 있는 동안만, 켤 때마다 주소가 바뀐다)

온라인에 올리기 (Render): 앱을 고쳤으면 `flutter build web` → `cd server && npm run web:copy` 로 `server/web` 을 새로 만들어 커밋한다. Render 에서 New → Blueprint 로 이 저장소를 고르면 `render.yaml` 대로 만들어진다. API 키와 온라인 DB(PostgreSQL 또는 MySQL) 접속 정보(`DB_URL` 주소, `DB_SSL_CA` 인증서)는 Render 화면에서 넣고, 표는 서버가 켜질 때 만들어진다.

</details>

<details>
<summary>데이터 관리 방법</summary>

- **이적 시장이 끝나면**: `server` 에서 `npm run players:build` (선수 사진과 경력 갱신).  새 명단은 `npm run rosters:save` 로 저장소에 남긴다 (온라인 서버가 켜지자마자 쓴다). 이어서 `npm run players:photos` 로 이번 시즌 유니폼 사진을 찾고, `server/scripts/cut-photos.py` 로 배경을 지운다 (공식 사진은 저작권 때문에 저장소에 없고 `.cache` 에만 저장된다)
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
