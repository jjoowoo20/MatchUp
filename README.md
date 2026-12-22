# MatchUp ⚽

프리미어리그 · 챔피언스리그 · 라리가 축구 정보 앱. 화면 위쪽 탭으로 리그를 바꾼다.

## 구조

```
Flutter 앱  ──HTTP──▶  Node.js 서버  ──▶  football-data.org  (경기, 순위, 득점, 구단, 선수)
                           ├──▶  TheSportsDB         (선수 사진, 키, 몸무게, 소개)
                           └──▶  MySQL               (사용자, 즐겨찾기)
```

- 앱은 **우리 서버만** 호출한다. 축구 API 키는 서버 `.env` 에만 둔다.
- 서버가 API 응답을 **공통 형태**로 바꿔서 내려준다 → API를 바꿔도 앱 코드는 그대로.
- 서버가 응답을 캐시한다 → 무료 API의 호출 제한 대비.
- football-data.org 키가 없으면 **TheSportsDB 공개 키로 실제 EPL 데이터**를 쓴다 (20개 구단, 라운드별 일정·결과, 결과로 계산한 순위, 선수 사진).
  - 무료 키 한계: 득점 랭킹·선수 시즌 기록 없음, 구단별 선수 명단은 일부(약 9명)만.
  - 끝난 라운드는 `server/.cache/thesportsdb.json` 에 저장 → 서버를 다시 켜도 다시 부르지 않음.
- `FOOTBALL_PROVIDER=mock` 이면 샘플 데이터.

## 폴더

```
lib/                         Flutter 앱
├─ main.dart, app.dart       시작점, 하단 탭(홈/일정/순위/선수/즐겨찾기)
├─ core/                     설정(서버 주소), API 클라이언트, 테마, 날짜 포맷
├─ models/                   Team, Match, Standing, Player, TeamDetail, Favorite
├─ services/                 FootballService(경기 데이터), FavoritesService(즐겨찾기)
├─ widgets/                  공통 위젯 (로딩/에러 처리, 경기 한 줄, 엠블럼)
└─ screens/
   ├─ home/                  최근 결과, 다가오는 경기, 진행 중 경기, 리그 소식(준비 중)
   ├─ fixtures/              주 단위 경기 일정 및 스코어
   ├─ standings/             순위표 (승점, 승무패, 득실차)
   ├─ players/               득점/도움 랭킹
   ├─ team/                  구단 정보, 최근 경기, 선수 명단
   ├─ player/                선수 상세 (프로필, 시즌 기록, 최근 경기)
   ├─ auth/                  로그인, 회원가입
   └─ favorites/             즐겨찾기 목록 (로그인 필요)

server/                      Node.js (Express)
├─ src/index.js              서버 시작점
├─ src/config.js             환경변수, 지원 리그 목록(LEAGUES)
├─ src/cache.js              메모리 캐시
├─ src/providers/            축구 API 어댑터 (mock, football-data)
├─ src/enrichers/            선수 프로필 보강 (TheSportsDB), 사진 보충 (Wikimedia)
├─ src/routes/               football.js(경기 데이터), auth.js(회원가입/로그인), favorites.js(즐겨찾기)
├─ src/middleware/auth.js    JWT 토큰 발급/검증
└─ db/schema.sql             MySQL 테이블 (users, favorites)
```

## 서버 API

| 메서드 | 경로 | 설명 |
|---|---|---|
| GET | `/api/health` | 서버 상태 |
| GET | `/api/leagues` | 지원 리그 목록 (PL, CL, PD). 아래 주소의 `PL` 자리에 다른 코드도 가능 |
| GET | `/api/leagues/PL/standings` | 순위표 |
| GET | `/api/leagues/PL/matches?from=YYYY-MM-DD&to=YYYY-MM-DD` | 기간별 경기 |
| GET | `/api/leagues/PL/scorers?limit=20` | 득점/도움 랭킹 |
| GET | `/api/teams/:id` | 구단 정보 + 선수 명단 |
| GET | `/api/teams/:id/matches?limit=5` | 구단 최근 경기 |
| GET | `/api/players/:id?league=PL` | 선수 상세 (기본 정보, 시즌 기록, 최근 경기, 프로필) |
| GET | `/api/img?url=...` | 엠블럼/사진 이미지 프록시 (football-data, TheSportsDB, Wikimedia 이미지만 허용. 웹 CORS 대응) |
| GET | `/api/photos/player?name=...&dob=YYYY-MM-DD` | 선수 얼굴 사진 (TheSportsDB, 분당 12회 제한 → 없으면 Wikimedia Commons, `server/.cache/photos.json` 에 저장). 없거나 아직 찾는 중이면 404 (뒤에서 계속 찾고, 앱이 잠시 뒤 다시 요청) |
| POST | `/api/auth/register` | 회원가입 `{email, password, nickname}` → `{token, user}` |
| POST | `/api/auth/login` | 로그인 `{email, password}` → `{token, user}` |
| GET | `/api/auth/me` | 내 정보 (토큰 확인용) 🔒 |
| GET | `/api/favorites` | 즐겨찾기 목록 🔒 |
| POST | `/api/favorites` | 즐겨찾기 추가 `{type, targetId, name, imageUrl}` 🔒 |
| DELETE | `/api/favorites/:type/:targetId` | 즐겨찾기 삭제 🔒 |

🔒 = 로그인 필요. 헤더에 `Authorization: Bearer <token>`

## 실행

### 1. 서버
```bash
cd server
npm install
cp .env.example .env      # 처음 한 번. 기본값은 mock 모드
# .env 의 JWT_SECRET 채우기 (없으면 서버가 안 켜짐)
#   node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
npm run dev               # http://localhost:3000
```

### 2. DB (로그인/즐겨찾기 쓸 때)
`server/.env` 의 `DB_PASSWORD` 를 채운 뒤:
```bash
cd server
npm run db:init           # matchup DB 와 테이블 생성 (여러 번 실행해도 안전)
```

### 3. 앱
```bash
flutter pub get
flutter run
```
- 안드로이드 에뮬레이터는 자동으로 `10.0.2.2:3000` 으로 접속.
- 실제 폰에서는 PC IP로: `flutter run --dart-define=API_BASE_URL=http://192.168.x.x:3000/api`

## 사용하는 무료 API

| API | 용도 | 무료 조건 | 키 |
|---|---|---|---|
| [football-data.org](https://www.football-data.org) | 경기 일정·결과, 순위, 득점 랭킹, 구단·선수 | EPL 포함 주요 리그, 분당 10회, 실시간 점수 지연 가능 | [가입 후 발급](https://www.football-data.org/client/register) |
| [TheSportsDB](https://www.thesportsdb.com) | 선수 사진, 키, 몸무게, 출생지, 소개 | 분당 30회 | 공개 키 `123` (가입 불필요) |

- football-data.org 무료 플랜에서는 선수별 상세 기록(출전 시간, 경고 등)이 막혀 있을 수 있다. 막히면 서버가 자동으로 **득점 랭킹의 기록(출전/득점/도움)**으로 대체한다.
- Wikimedia Commons 사진은 자유 라이선스지만 대부분 **출처·작가 표시**가 필요하다 (CC BY / BY-SA). 앱을 공개 배포하려면 화면에 출처를 넣을 것.
- TheSportsDB 무료 키는 이름 검색 결과가 1명뿐이라 동명이인이 잡힐 수 있다. 그래서 **생년월일이 일치할 때만** 프로필을 붙인다.
- 그 외 후보였던 API-Football(api-sports)은 무료 플랜이 하루 100회이고 시즌 제한이 있어서 제외했다.

## 실제 축구 API 연결

1. https://www.football-data.org/client/register 에서 무료 가입 → 이메일로 키가 옴
2. `server/.env` 에 붙여넣기만 하면 된다 (`FOOTBALL_PROVIDER=auto` 라서 키가 있으면 자동으로 실제 데이터 사용)
```
FOOTBALL_API_KEY=발급받은키
```
3. 서버 재시작 후 `http://localhost:3000/api/health` 에서 `"provider":"football-data"` 확인
다른 API를 쓰려면 `server/src/providers/` 에 같은 함수(`getStandings`, `getMatches`, `getScorers`, `getTeam`, `getTeamMatches`)를 가진 파일을 만들고 `providers/index.js` 에 등록하면 된다.

## 리그 추가

1. `server/src/config.js` 의 `ALL_LEAGUES` 에 리그 코드를 추가
2. `lib/core/league.dart` 의 `League` 에 같은 코드를 추가 (화면 위쪽 탭에 자동으로 나옴)
3. 새 구단·선수의 한글 이름을 `lib/core/names_ko.dart`, `lib/core/names_ko_players.dart` 에 추가 (없으면 영어로 표시)

챔피언스리그와 라리가는 football-data.org 키가 있을 때만 나온다. 키가 없으면 프리미어리그만 지원.

## 개발 순서 / 진행 상황

- [x] 1. 축구 API 선정 (football-data.org + TheSportsDB) — 실제 키로 연결 테스트는 남음
- [x] 2. API에서 데이터 받아오기 (서버 + mock)
- [x] 3. Flutter 기본 화면 구성
- [x] 4. 경기 일정 및 순위표 (기본)
- [x] 5. 선수·구단 상세 페이지 (기본)
- [x] 6. 로그인 및 즐겨찾기 (이메일 회원가입/로그인, JWT)
- [x] 7. 디자인 개선 → 축구 게임풍 다크 UI (네온 라임, 사선 패널, 선수 카드)
- [x] 8. 구단 엠블럼 + 선수 얼굴 사진 (랭킹, 명단, 상세, 즐겨찾기)
- [x] 9. 키 없이 실제 EPL 데이터 (TheSportsDB), 한국어/영어 전환 (KO | EN)
- [x] 10. 챔피언스리그, 라리가 추가 (리그 탭), 선수 한글 이름 전체
- [ ] 리그 소식 (뉴스 소스 필요)

## 로그인 방식

- 이메일 + 비밀번호로 가입. 비밀번호는 **bcrypt 해시**로만 DB에 저장된다.
- 로그인하면 서버가 **JWT 토큰**(기본 7일)을 준다. 앱은 토큰을 `flutter_secure_storage`(기기 보안 저장소)에 보관하고 요청마다 헤더에 붙인다.
- 앱 시작 시 저장된 로그인을 불러오고, 서버에 `/auth/me` 로 토큰이 아직 유효한지 확인한다. 만료되면 자동 로그아웃.
- 경기/순위 등은 로그인 없이 볼 수 있고, **즐겨찾기만 로그인 필요**. 로그인 안 한 상태에서 ☆ 를 누르면 로그인 화면이 뜬다.
- 아직 없는 것: 비밀번호 찾기, 소셜 로그인, 로그인 시도 횟수 제한, 회원 탈퇴

## 주의: 비밀 값

`server/.env` 에는 API 키, DB 비밀번호, JWT_SECRET 이 들어가므로 **git 에 올라가지 않도록** `.gitignore` 에 등록되어 있다.
새 환경에서는 `server/.env.example` 을 복사해서 `.env` 를 만든다.
