# 런슐랭 (Runchelin) 

지역별 러너 커뮤니티를 제공하는 Spring Boot + MyBatis + Vue 3 프로젝트입니다.

## 기술 구성

- Backend: Spring Boot 4, Java 25, Spring MVC REST API
- Persistence: MyBatis Mapper / Repository 계층 / MySQL
- Frontend: Vue 3, Vue Router 4, Vite
- Authentication: 기존 `/api/members` 세션 기반 회원 API 재사용

## 프로젝트 구조

```text
springproject2/
├── course-data/                        # 마라톤 코스 원본 데이터 (GPX / GeoJSON)
│   ├── gpxkorea/                       # GPX Korea 수집 코스 데이터
│   └── incoming/                       # 신규 수집/검증 대기 코스 데이터
├── docs/                               # 기획, API 명세, DDL, 코스 검증 문서
│   ├── marathon-community-*.md         # 요구사항, API 명세, 유스케이스, WBS, 인수기준
│   ├── marathon-community-ddl.sql      # 커뮤니티 DDL 초안
│   ├── marathon-community-wireframe.html
│   ├── marathon-course-data.md         # 코스 데이터 및 출처 문서
│   └── marathon-course-review.md       # 코스 검증 페이지 가이드
├── prototypes/                         # 마라톤 상세/리뷰 HTML 프로토타입
├── frontend/                           # Vue 3 + Vite
│   ├── public/
│   │   └── courses/                    # 공개용 코스 데이터 (published-courses.json, geojson/)
│   ├── scripts/
│   │   ├── build-published-courses.mjs # 코스 데이터 퍼블리시 빌드 스크립트
│   │   └── build-published-courses.test.mjs
│   ├── src/
│   │   ├── assets/                     # 공용 CSS (base.css, main.css)
│   │   ├── components/
│   │   │   ├── MarathonCourseMap.vue   # 마라톤 코스 지도 컴포넌트
│   │   │   └── TravelCard.vue
│   │   ├── composables/
│   │   │   └── useMember.js            # 회원 세션 상태 컴포저블
│   │   ├── router/
│   │   │   └── index.js                # 기존 검색/QnA/AI 채팅 라우터 정의
│   │   ├── services/
│   │   │   ├── api.js                  # 회원 세션, 커뮤니티, 마라톤 API 호출
│   │   │   └── publishedCourses.js     # 퍼블리시된 코스 GeoJSON 로더
│   │   ├── views/
│   │   │   ├── HomeView.vue
│   │   │   ├── AccountView.vue
│   │   │   ├── CommunityListView.vue
│   │   │   ├── MarathonDetailView.vue
│   │   │   ├── MarathonReviewsView.vue
│   │   │   ├── PostDetailView.vue
│   │   │   ├── PostFormView.vue
│   │   │   ├── AIChatView.vue
│   │   │   ├── QnaView.vue
│   │   │   └── SearchView.vue
│   │   ├── App.vue
│   │   ├── main.js
│   │   ├── router.js                   # 활성 Vue Router 설정
│   │   ├── style.css
│   │   ├── course-review.js            # 코스 검증 페이지 스크립트
│   │   └── course-review.css
│   ├── course-review.html              # 코스 검증 페이지 진입점
│   ├── index.html
│   ├── package.json
│   └── vite.config.js
├── src/
│   ├── main/
│   │   ├── java/com/enjoytrip/web/
│   │   │   ├── config/                 # DB 스키마 마이그레이션 및 AI Tool 설정
│   │   │   ├── controller/             # REST API / SPA fallback (Community, Marathon, Member, QnA, Tour, AI, Home)
│   │   │   ├── service/                # 비즈니스 로직
│   │   │   ├── repository/             # Repository 인터페이스 및 구현
│   │   │   ├── dao/                    # MyBatis Mapper 인터페이스 및 TypeHandler
│   │   │   ├── model/                  # 도메인 및 API 응답 모델
│   │   │   ├── exception/              # 커스텀 예외
│   │   │   ├── planner/                # AI 여행 질의 계획 (TravelPlanner)
│   │   │   ├── resource/               # AI Tool 리소스
│   │   │   ├── tool/                   # Spring AI Tool 정의 (TourTools)
│   │   │   └── EnjoytripApplication.java
│   │   └── resources/
│   │       ├── mappers/
│   │       │   ├── BoardMapper.xml
│   │       │   ├── MarathonMapper.xml
│   │       │   └── UserMapper.xml
│   │       ├── prompts/
│   │       │   └── attraction-summary.txt
│   │       ├── static/                 # Vite 빌드 결과 (index.html, assets/, courses/, ai-chat.*)
│   │       ├── application.properties
│   │       ├── schema.sql
│   │       └── marathonSampleData.sql
│   └── test/
│       └── java/com/enjoytrip/web/
│           ├── controller/MarathonControllerTest.java
│           ├── dao/MarathonExtraInfoTypeHandlerTest.java
│           ├── planner/TravelPlannerTest.java
│           ├── service/BoardServiceTest.java
│           └── service/MarathonServiceTest.java
├── .env.example
└── pom.xml
```

## 구현된 커뮤니티 기능

- 전체 게시글 및 지역별 게시글 조회
- 제목/본문 검색
- 페이지네이션
- 게시글 상세 조회 및 조회수 증가
- 로그인 회원 게시글 작성
- 작성자 본인 게시글 수정/삭제
- 게시글 작성자 권한 서버 검증
- 기존 세션 및 CSRF 토큰을 통한 요청 검증
- 게시글 작성/수정 시 선택형 마라톤 대회 연결 (미선택 가능)
- 게시글 목록/상세에서 연결된 마라톤 요약 정보 표시

지역은 서울, 부산, 대구, 인천, 광주, 대전, 울산, 세종, 경기, 강원, 충북, 충남, 전북, 전남, 경북, 경남, 제주를 사용합니다.

## Vue 개발 실행

터미널 1: Spring Boot 백엔드 실행

```bash
./mvnw spring-boot:run
```

Windows에서는 다음 명령을 사용합니다.

```powershell
.\mvnw.cmd spring-boot:run
```

터미널 2: Vue 개발 서버 실행

```bash
cd frontend
npm install
npm run dev
```

개발 시 브라우저는 `http://localhost:5173`으로 접속합니다. Vite가 `/api`와 `/ai` 요청을 `http://localhost:8080`으로 프록시합니다.

## 통합 실행 (배포용 정적 파일)

Vue 코드를 수정한 후 프론트엔드 디렉터리에서 빌드합니다.

```bash
cd frontend
npm install
npm run build
```

**현재 업로드된 코드에는 통합 배포 경로 불일치가 있습니다.** `frontend/vite.config.js`는 `base: '/'`, `outDir: '../src/main/resources/static'`로 설정되어 빌드 결과를 `src/main/resources/static/` 바로 아래에 생성합니다. 반면 `HomeController`는 `forward:/vue-app/index.html`을 반환합니다. 따라서 현재 설정 그대로는 Spring Boot 통합 실행 시 Vue 진입 파일 경로가 일치하지 않습니다.

통합 배포를 사용하기 전에 다음 두 설정을 같은 경로로 맞춰야 합니다.

- Vite 빌드 결과를 `src/main/resources/static/vue-app/`에 둘 경우: `base`를 `/vue-app/`로 설정하고 `outDir`을 `../src/main/resources/static/vue-app`로 지정합니다. Vue Router의 history base도 `createWebHistory(import.meta.env.BASE_URL)`를 사용해야 합니다.
- Vite 빌드 결과를 `src/main/resources/static/`에 둘 경우: `HomeController`의 forward 경로를 `/index.html`로 맞추고, 정적 리소스 경로와 Vue Router base가 루트(`/`)를 기준으로 동작하는지 확인합니다.

경로를 맞춘 뒤 Spring Boot를 패키징하고 `http://localhost:8080`에서 직접 URL 접근 및 새로고침을 검증합니다. Vue 개발 서버(`http://localhost:5173`) 실행과 Spring Boot 통합 정적 실행은 서로 다른 실행 방식입니다.

## DB 설정 및 초기화

### 접속 설정

`src/main/resources/application.properties`의 기본값은 다음과 같습니다. 환경변수 또는 프로젝트 루트의 선택적 `.env` 파일로 덮어쓸 수 있습니다.

```properties
DB_URL=jdbc:mysql://localhost:3306/ssafy_gear?serverTimezone=UTC&createDatabaseIfNotExist=true
DB_USERNAME=ssafy
DB_PASSWORD=ssafy
```

실제 기본값도 `ssafy_gear`, `ssafy`, `ssafy`로 지정되어 있습니다. 운영 환경에서는 기본 계정/비밀번호를 사용하지 말고 별도 계정과 비밀값을 주입해야 합니다.

프로젝트 루트의 `.env.example`에는 현재 `OPENAI_API_KEY`, `OPENAI_BASE_URL`만 정의되어 있습니다. DB 설정이나 관광공사 API 키를 `.env`로 관리하려면 다음 항목을 별도로 추가해야 합니다.

```properties
DB_URL=jdbc:mysql://localhost:3306/ssafy_gear?serverTimezone=UTC&createDatabaseIfNotExist=true
DB_USERNAME=ssafy
DB_PASSWORD=ssafy
TOUR_API_KEY=
OPENAI_API_KEY=
OPENAI_BASE_URL=
```

`application.properties`는 `spring.config.import=optional:file:./.env[.properties]`로 프로젝트 루트 `.env`를 선택적으로 읽습니다. 배포 환경에서는 OS 환경변수나 배포 플랫폼의 Secret 설정을 사용하는 편이 안전합니다.

### 스키마 초기화 동작

- `spring.sql.init.mode=always`이므로 Spring Boot 시작 시 `classpath:schema.sql`을 실행합니다.
- `schema.sql`에는 `CREATE DATABASE IF NOT EXISTS ssafy_gear`, `USE ssafy_gear` 및 각 테이블의 `CREATE TABLE IF NOT EXISTS`가 정의되어 있습니다.
- `DROP TABLE`은 사용하지 않으므로 스크립트가 기존 행 데이터를 삭제하지 않습니다.
- `IF NOT EXISTS`는 테이블이 없을 때 생성하는 구문이지, 이미 존재하는 테이블의 컬럼·타입·인덱스를 자동으로 최신화하는 마이그레이션 기능은 아닙니다.
- 기존 `board_posts`를 위한 `BoardSchemaMigration`은 시작 시 `marathon_id` 컬럼과 `idx_board_posts_marathon` 인덱스가 있는지 검사하고, 없는 경우에만 추가합니다. 그 외의 스키마 변경은 별도 마이그레이션이 필요합니다.

신규 개발 환경에서는 MySQL 서버에 DB와 애플리케이션 계정을 준비해야 합니다. 기본 개발 계정 예시는 다음과 같습니다. `CREATE USER`와 DB 권한 부여는 관리자(root) 계정으로 실행합니다.

```sql
CREATE DATABASE IF NOT EXISTS ssafy_gear
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS 'ssafy'@'localhost' IDENTIFIED BY 'ssafy';
GRANT ALL PRIVILEGES ON ssafy_gear.* TO 'ssafy'@'localhost';
```

`schema.sql`이 실행될 때 사용할 DB 계정은 해당 데이터베이스와 테이블에 접근할 수 있어야 합니다. 운영 환경에서는 `ssafy`와 같은 공용 개발 계정 대신 권한을 제한한 별도 계정을 사용합니다.

### 데이터베이스 스키마

현재 `schema.sql`에서 생성하는 테이블은 7개입니다.

| 테이블 | 주요 컬럼 | 키·제약조건 및 용도 |
|---|---|---|
| `members` | `id`, `email`, `name`, `region`, `password_hash`, `auth_version` | `id` PK, `email` UNIQUE. 회원 및 세션 버전 관리 |
| `password_resets` | `token_hash`, `member_id`, `expires_at` | `token_hash` PK, `member_id` → `members.id` FK (`ON DELETE CASCADE`). 비밀번호 재설정 토큰 저장 |
| `board_posts` | `post_id`, `member_id`, `marathon_id`, `author_name`, `region`, `title`, `content`, `view_count`, `created_at`, `updated_at` | `post_id` PK, `member_id` → `members.id` FK (`ON DELETE SET NULL`). 지역/작성자/마라톤 조회 인덱스 |
| `qna_posts` | `id`, `author_id`, `title`, `content`, `created_at` | `id` PK, `author_id` → `members.id` FK (`ON DELETE CASCADE`). QnA 글 |
| `qna_replies` | `id`, `post_id`, `author_id`, `content`, `created_at` | `id` PK, `post_id` → `qna_posts.id` 및 `author_id` → `members.id` FK (모두 `ON DELETE CASCADE`). QnA 답글 |
| `marathons` | `id`, `external_id`, `slug`, `name`, `description`, `type`, `scale`, `official_site`, 대회·접수 일정, `region`, `venue`, `address`, `latitude`, `longitude`, `extra_info` | `id` PK, `external_id` UNIQUE, `slug` UNIQUE. 마라톤 대회 기본 정보 |
| `marathon_courses` | `id`, `marathon_id`, `raw_name`, `course_type`, `price` | `id` PK, `marathon_id` → `marathons.id` FK (`ON DELETE CASCADE`). 대회별 코스 및 참가비 |

주요 컬럼 상세:

- `members`: `email`은 최대 254자, `name` 50자, `region` 50자이며 기본 지역값은 `아직 정하지 않았어요`입니다. 비밀번호는 `password_hash`에 해시로 저장하고 `auth_version`으로 기존 로그인 세션의 유효성을 확인합니다.
- `board_posts`: `content`는 `MEDIUMTEXT`, 조회수는 `view_count`, 작성·수정 시각은 `created_at`, `updated_at`에 저장합니다. `idx_board_posts_region_created(region, created_at, post_id)`, `idx_board_posts_member(member_id)`, `idx_board_posts_marathon(marathon_id)` 인덱스가 있습니다.
- `marathons`: 대회 기간은 `start_date`, `end_date`, 시간은 `start_time`, `end_time`, 접수 기간은 `reg_start_date`, `reg_end_date`에 저장합니다. 추가 주최·기념품 등 부가 정보는 JSON 타입인 `extra_info`에 저장합니다.
- `marathon_courses.course_type`은 `FULL`, `HALF`, `10K`, `5K`, `ETC` ENUM입니다. 현재 코스 테이블에는 코스명·유형·가격이 있으며 상세 경로 좌표 데이터는 없습니다.

테이블 관계:

- 회원 1명은 여러 커뮤니티 게시글을 작성할 수 있습니다. 회원 탈퇴 시 `board_posts.member_id`는 `NULL`로 남습니다.
- 회원 탈퇴 시 `password_resets`, `qna_posts`, `qna_replies`의 관련 데이터는 FK의 `ON DELETE CASCADE`에 따라 삭제됩니다.
- QnA 글 삭제 시 해당 답글도 삭제됩니다.
- 마라톤 대회 삭제 시 연결된 `marathon_courses`는 삭제됩니다.
- `board_posts.marathon_id`는 nullable 컬럼이며 현재 스키마에는 `marathons.id`를 직접 참조하는 FK가 없습니다. 게시글 작성/수정 시 `MarathonService`가 대회 ID 존재 여부를 검사하고, 조회 시 `LEFT JOIN`으로 대회 요약을 가져옵니다. 따라서 DB를 직접 수정하는 작업까지 포함한 참조 무결성은 향후 FK 또는 별도 마이그레이션으로 보강할 수 있습니다.

문자셋은 DB 기본값 `utf8mb4` / `utf8mb4_unicode_ci`를 사용합니다. `members`, `password_resets`, `board_posts`, `marathons`, `marathon_courses`는 테이블 생성문에도 InnoDB와 utf8mb4가 지정되어 있습니다. QnA 테이블 생성문은 엔진/문자셋을 별도로 지정하지 않으므로 DB 기본 설정을 따릅니다.

### 마라톤 샘플 데이터

`src/main/resources/marathonSampleData.sql`은 대회 샘플 3개와 코스 11개를 등록합니다.

| 대회 | 샘플 코스 수 |
|---|---:|
| 2026 서울 라이프 마라톤 | 2 |
| 2026 JUST RUN10 남양주 | 2 |
| 2026 화성 효 마라톤 대회 | 7 |
| **합계** | **3개 대회 / 11개 코스** |

이 SQL은 `INSERT`를 수행하지만 `ON DUPLICATE KEY UPDATE` 또는 중복 방지 로직이 없습니다. 같은 DB에 반복 실행하지 마세요. MySQL CLI에서 UTF-8 한글 입력 문제가 발생하면 먼저 `SET NAMES utf8mb4;`를 실행한 뒤 SQL 파일을 한 번 실행합니다.

```sql
SET NAMES utf8mb4;
SOURCE C:/경로/enjoytrip-web/src/main/resources/marathonSampleData.sql;
```

## 마라톤 대회 선택 및 게시글 연동

- 게시글 작성/수정 화면은 `GET /api/marathons/options`로 대회 목록을 불러와 일반 `<select>` 선택 상자로 표시합니다. 별도 검색 UI나 검색 파라미터는 없습니다.
- 선택은 선택 사항입니다. 미선택 시 `marathonId: null`을 전송하고 `board_posts.marathon_id`에 `NULL`을 저장합니다.
- 대회를 선택하면 `BoardService`가 `MarathonService.validateOptionalMarathon()`을 통해 ID가 양수이며 실제 `marathons` 행이 존재하는지 확인합니다.
- 수정 화면은 기존 `marathonId`를 선택값으로 복원합니다. 다른 대회로 변경하거나 `대회와 연결하지 않음`을 선택해 연결을 해제할 수 있습니다.
- 게시글 목록·상세 MyBatis 조회는 `marathons`를 `LEFT JOIN`하고 `marathonSummary`에 대회명, 개최일, 지역/장소, 공식 홈페이지 URL을 매핑합니다.
- `MarathonSummary` 응답 필드는 `marathonId`, `name`, `eventDate`, `location`, `detailUrl`입니다.
- 현재 선택 API는 `marathons`의 대회 요약만 반환합니다. `marathon_courses`의 코스 목록이나 참가비를 제공하는 API는 아직 없습니다.

## API 목록

아래 목록은 업로드된 서버 코드의 Controller 매핑을 기준으로 정리했습니다. 인증은 별도 표시가 없는 한 해당 Controller에서 로그인 검증을 하지 않는다는 뜻입니다.

### 회원 API — `/api/members`

| Method | Endpoint | 요청 데이터 | 인증·설명 |
|---|---|---|---|
| GET | `/api/members/session` | 없음 | 공개. 현재 회원 정보(`member`)와 CSRF 토큰(`csrf`) 반환. 비로그인 상태에서는 `member`가 `null` |
| GET | `/api/members/me` | 없음 | 로그인 필요. 현재 회원 정보 반환 |
| POST | `/api/members/signup` | form: `email`, `name`, `password` | CSRF 필요. 회원가입 후 세션 로그인 |
| POST | `/api/members/login` | form: `email`, `password` | CSRF 필요. 로그인 세션 생성 |
| POST | `/api/members/logout` | 없음 | 로그인 세션의 CSRF 토큰 필요. 세션 종료 |
| POST | `/api/members/update` | form: `name`, `region` | 로그인 및 CSRF 필요. 회원 정보 수정 |
| POST | `/api/members/delete` | 없음 | 로그인 및 CSRF 필요. 회원 탈퇴 |
| POST | `/api/members/password-request` | form: `email` | CSRF 필요. 비밀번호 재설정 토큰 발급 요청 |
| POST | `/api/members/password-reset` | form: `token`, `password` | CSRF 필요. 유효한 재설정 토큰으로 비밀번호 변경 |

회원 POST 요청은 `application/x-www-form-urlencoded` 형식이며, 먼저 `GET /api/members/session`으로 받은 `csrf`를 `X-CSRF-Token` 헤더에 전달합니다. 세션 쿠키도 함께 유지해야 합니다. 현재 `ResetOutbox` 구현은 이메일을 발송하지 않고 프로젝트 실행 위치의 `resetbox-dir`에 재설정 토큰이 포함된 텍스트 파일을 생성하는 개발용 어댑터입니다.

### 커뮤니티 API — `/api/community/posts`

| Method | Endpoint | 요청 데이터 | 인증·설명 |
|---|---|---|---|
| GET | `/api/community/posts` | Query: `region`, `keyword`, `page` | 공개. 게시글 목록 및 페이지 정보 |
| GET | `/api/community/posts/{postId}` | Query 선택: `increaseView` (기본 `true`) | 공개. 게시글 상세. `false`이면 조회수 증가 없이 조회 |
| POST | `/api/community/posts` | JSON: `region`, `title`, `content`, `marathonId` | 로그인 및 CSRF 필요. 게시글 작성 |
| PUT | `/api/community/posts/{postId}` | JSON: `region`, `title`, `content`, `marathonId` | 로그인·CSRF 및 작성자 본인 확인 필요. 게시글 수정 |
| DELETE | `/api/community/posts/{postId}` | 없음 | 로그인·CSRF 및 작성자 본인 확인 필요. 게시글 삭제 |

목록 Query 규칙:

- `region`: 미지정/빈 문자열이면 전체, 지역값을 지정하면 해당 지역만 조회합니다. `전국`은 전체 조회용 필터이며 게시글 작성 지역으로는 사용할 수 없습니다.
- 지역값은 서울, 부산, 대구, 인천, 광주, 대전, 울산, 세종, 경기, 강원, 충북, 충남, 전북, 전남, 경북, 경남, 제주, 전국 중 하나입니다.
- `keyword`: 제목 또는 본문 검색, 최대 50자입니다.
- `page`: 1부터 시작하며 페이지당 10개입니다. 범위를 벗어나면 서비스 계층에서 유효한 페이지로 보정합니다.
- 목록 응답은 `posts`, `page`, `pageSize`, `totalCount`, `totalPages`, `region`, `keyword`를 포함하는 `BoardPage`입니다.

게시글 작성/수정 JSON 예시:

```json
{
  "region": "서울",
  "title": "대회 참가 후기",
  "content": "대회 참가 경험을 공유합니다.",
  "marathonId": 1
}
```

`marathonId`는 생략하거나 `null`로 보내면 대회와 연결하지 않습니다. 숫자 ID를 보내면 서버가 대회 존재 여부를 검증합니다. 수정 시에도 `marathonId: null`을 보내 연결을 해제할 수 있습니다. 쓰기 요청에는 `X-CSRF-Token` 헤더와 동일 세션 쿠키가 필요합니다.

### 마라톤 API — `/api/marathons`

| Method | Endpoint | 요청 데이터 | 인증·설명 |
|---|---|---|---|
| GET | `/api/marathons/options` | 없음 | 공개. 게시글 작성/수정 선택 상자용 전체 대회 목록 |

응답은 배열이며 각 항목은 `marathonId`, `name`, `eventDate`, `location`, `detailUrl`을 포함합니다. 검색·지역 필터·페이지 파라미터는 구현되어 있지 않습니다. 현재 별도 대회 상세 조회 API나 코스 조회 API도 없습니다.

### QnA API — `/api/qna`

| Method | Endpoint | 요청 데이터 | 인증·설명 |
|---|---|---|---|
| GET | `/api/qna` | 없음 | 공개. QnA 글 목록 |
| GET | `/api/qna/{id}` | 없음 | 공개. QnA 글 상세 |
| GET | `/api/qna/{id}/replies` | 없음 | 공개. 해당 글의 답글 목록 |
| POST | `/api/qna` | JSON: `title`, `content` | 로그인 및 CSRF 필요. QnA 글 작성 |
| POST | `/api/qna/{id}/replies` | JSON: `content` | 로그인 및 CSRF 필요. 답글 작성 |
| PUT | `/api/qna/{id}` | JSON: `title`, `content` | 로그인·CSRF 및 작성자 본인 확인 필요. 수정 |
| DELETE | `/api/qna/{id}` | 없음 | 로그인·CSRF 및 작성자 본인 확인 필요. 삭제 |

QnA 입력 제한은 제목 1~120자, 본문 1~5,000자, 답글 1~2,000자입니다. 이 API는 백엔드에 구현되어 있지만 현재 활성 Vue 라우터에는 QnA 화면 경로가 등록되어 있지 않습니다.

### 관광공사 API 프록시 — `/api/tour`

| Method | Endpoint | Query | 설명 |
|---|---|---|---|
| GET | `/api/tour/ldongCode2` | 공통 관광 Query 파라미터 | 한국관광공사 지역 코드 조회 |
| GET | `/api/tour/areaBasedList2` | 공통 관광 Query 파라미터 | 지역 기반 관광지 목록 |
| GET | `/api/tour/detailCommon2` | 공통 관광 Query 파라미터 | 관광지 공통 상세 |
| GET | `/api/tour/detailIntro2` | 공통 관광 Query 파라미터 | 관광지 소개 상세 |

허용 Query 파라미터는 `numOfRows`, `pageNo`, `lDongRegnCd`, `lDongSignguCd`, `contentTypeId`, `contentId`, `arrange`입니다. 기본 조회 건수는 20, 기본 페이지는 1입니다. `numOfRows`는 최대 2,000, `pageNo`는 1 이상이며 `arrange`는 A~Q 값만 허용합니다. 서버 환경변수 `TOUR_API_KEY`가 필요합니다.

### AI 여행 채팅 API — `/ai`

| Method | Endpoint | 요청 데이터 | 설명 |
|---|---|---|---|
| POST | `/ai/chat` | JSON: `message` | 관광지 탐색 도구 및 Spring AI를 사용하는 여행 질의 응답 |

요청 메시지는 1~500자이며 응답은 `{ "answer": "..." }` 형식입니다. Spring AI 설정에 `OPENAI_API_KEY`가 필요할 수 있습니다. 이 API는 기존 여행/관광 AI 채팅 기능이며, 마라톤 게시글을 모아 요약하는 기능과는 별개입니다.

### 프론트엔드 라우팅 적용 상태

`frontend/src/main.js`는 `frontend/src/router.js`를 불러옵니다. 현재 활성 라우터에는 `/`, `/home`, `/account`, `/community`, `/community/write`, `/community/posts/:postId`, `/community/posts/:postId/edit`가 등록되어 있습니다.

`frontend/src/router/index.js`에는 검색·QnA·AI 채팅 경로가 별도로 정의되어 있지만 현재 `main.js`에서 이 파일을 import하지 않습니다. 따라서 해당 View 파일과 백엔드 API가 존재하더라도 현재 활성 Vue 라우터를 통한 화면 접근은 연결되지 않은 상태입니다.

## 테스트 현황

현재 `src/test`에는 다음 단위 테스트가 있습니다.

- `TravelPlannerTest`: 여행 질의에서 지역/상세 조회 계획을 생성하는 규칙 테스트
- `MarathonServiceTest`: 선택 목록 위임, `marathonId = null` 허용, 존재하는 ID 허용, 존재하지 않거나 0 이하인 ID 거부 테스트

현재 테스트 소스에는 마라톤 Controller·MyBatis SQL·실제 MySQL을 함께 검증하는 통합 테스트가 포함되어 있지 않습니다. 게시글 저장/수정 및 `LEFT JOIN` 결과는 개발 DB에서 별도로 검증해야 합니다.

## 후속 개발 범위

다음은 현재 업로드된 코드에서 아직 구현되지 않았거나 배포 전에 보완해야 할 범위입니다.

### 마라톤 기능 확장

- 마라톤 대회 상세 조회 API 및 상세 화면: 현재는 작성/수정 화면용 `/api/marathons/options`만 있습니다.
- `marathon_courses` 조회 API 및 화면: DB에는 코스명, 코스 유형, 참가비가 저장되어 있지만 현재 MarathonMapper는 대회 선택용 요약 정보만 조회합니다.
- 대회별 커뮤니티 게시글 조회: 현재 커뮤니티 목록 API는 지역·키워드·페이지 기준이며 `marathonId` 필터는 없습니다. 대회 상세 페이지에서 관련 게시글을 모아보는 기능이 필요합니다.
- 마라톤 게시글 AI 요약: 특정 대회에 연결된 게시글을 수집해 후기·코스 팁을 요약하는 API는 아직 없습니다. 기존 `/ai/chat`은 여행/관광 질의 응답 API입니다.
- 코스 지도 시각화: 현재 대회 좌표(`latitude`, `longitude`)는 있지만 코스 경로 좌표·폴리라인 데이터와 지도 화면은 없습니다.
- `board_posts.marathon_id`의 DB 외래 키 적용 여부 검토: 현재는 nullable 컬럼과 인덱스, 서비스 계층 ID 검증으로 관리합니다.

### 커뮤니티 및 계정 확장

- 댓글 및 좋아요
- 완주 이력 및 회원 칭호
- 비밀번호 재설정 이메일 발송: 현재 `ResetOutbox`는 토큰을 로컬 `resetbox-dir` 파일에 기록하는 개발용 구현이므로 실제 배포에서는 이메일 발송 어댑터로 교체해야 합니다.
- QnA·관광 검색·AI 채팅 View를 현재 활성 `router.js`에 연결하거나, 사용하지 않을 경우 오래된 `router/index.js` 및 미연결 화면 정리

### 배포 전 확인

- `vite.config.js`의 빌드 출력 경로와 `HomeController`의 `forward:/vue-app/index.html` 경로 불일치 해결
- Vue 빌드 후 정적 파일 경로, API 프록시, Vue Router 직접 URL 접근 및 새로고침 검증
- DB 및 외부 API 키를 환경변수/Secret으로 분리하고 저장소에 실제 키가 포함되지 않도록 확인
- 신규 DB 초기화와 기존 DB 재시작을 각각 테스트하고, `marathonSampleData.sql`은 중복 실행하지 않도록 관리
## 마라톤 코스 검증

- [코스 데이터와 출처](docs/marathon-course-data.md)
- [검증 페이지 실행과 결과 내보내기](docs/marathon-course-review.md)
