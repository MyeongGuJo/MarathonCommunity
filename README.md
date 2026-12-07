# 마라토너 (Marathoner)

지역별 러너 커뮤니티를 제공하는 Spring Boot + MyBatis + Vue 3 프로젝트입니다.

## 기술 구성

- Backend: Spring Boot 4, Java 25, Spring MVC REST API
- Persistence: MyBatis Mapper / Repository 계층 / MySQL
- Frontend: Vue 3, Vue Router 4, Vite
- Authentication: 기존 `/api/members` 세션 기반 회원 API 재사용

## 프로젝트 구조

```text
springproject2/
├── frontend/                         # Vue 3 + Vite
│   ├── src/
│   │   ├── components/
│   │   ├── services/api.js            # 회원 세션 및 커뮤니티 API 호출
│   │   ├── views/
│   │   │   ├── HomeView.vue
│   │   │   ├── AccountView.vue
│   │   │   ├── CommunityListView.vue
│   │   │   ├── PostDetailView.vue
│   │   │   └── PostFormView.vue
│   │   ├── App.vue
│   │   ├── router.js
│   │   └── style.css
│   ├── package.json
│   └── vite.config.js
└── src/main/
    ├── java/com/enjoytrip/web/
    │   ├── controller/                # REST API / SPA fallback
    │   ├── service/                   # 비즈니스 로직
    │   ├── repository/                # Repository 인터페이스 및 구현
    │   ├── dao/                        # MyBatis Mapper Interface
    │   ├── model/                      # 도메인 및 API 응답 모델
    │   └── config/                     # DB 호환 마이그레이션
    └── resources/
        ├── mappers/BoardMapper.xml
        ├── mappers/MarathonMapper.xml
        ├── schema.sql
        └── static/vue-app/             # Vite build 결과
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

개발 시 브라우저는 `http://localhost:5173`으로 접속합니다. Vite가 `/api` 요청을 `http://localhost:8080`으로 프록시합니다.

## 통합 실행 (배포용 정적 파일)

Vue 코드를 수정한 후 다음 명령으로 빌드합니다.

```bash
cd frontend
npm install
npm run build
```

빌드 결과는 `src/main/resources/static/vue-app/`에 생성됩니다. 이후 Spring Boot만 실행하고 `http://localhost:8080`으로 접속하면 됩니다.

`HomeController`가 `/`, `/account`, `/community/**` 경로를 Vue의 `index.html`로 전달하므로 Vue Router history mode의 직접 URL 접근과 새로고침을 지원합니다.

## DB 설정

프로젝트 루트의 `.env.example`을 `.env`로 복사하고 MySQL 접속 정보를 수정합니다.

```properties
DB_URL=jdbc:mysql://localhost:3306/ssafy_gear?serverTimezone=UTC&createDatabaseIfNotExist=true
DB_USERNAME=ssafy
DB_PASSWORD=ssafy
```

기본 데이터베이스는 `ssafy_gear`입니다. `schema.sql`은 데이터베이스와 테이블에 `IF NOT EXISTS`를 사용하며, 기존 회원/게시글 데이터를 삭제하지 않습니다. 신규 환경에서 DB 및 계정을 준비할 때는 root 권한으로 데이터베이스를 먼저 생성하고 `ssafy` 계정에 `ssafy_gear.*` 권한을 부여합니다. 애플리케이션 계정은 기존 DB 내부 테이블 작업에 필요한 권한만 갖도록 운영 환경에서 별도 관리합니다.

기존 `board_posts` 테이블이 이미 생성된 DB도 지원하기 위해 애플리케이션 시작 시 `BoardSchemaMigration`이 `marathon_id` 컬럼과 인덱스의 존재 여부를 확인합니다. 없는 경우에만 추가합니다. 이 과정에서 기존 게시글이나 회원 데이터는 삭제하지 않습니다.

마라톤 샘플 데이터가 필요한 신규/개발 DB에서는 `src/main/resources/marathonSampleData.sql`을 MySQL에서 한 번 실행합니다. 이 파일은 샘플 대회와 코스를 INSERT하므로 동일 DB에서 반복 실행하지 않습니다.

## 마라톤 대회 선택 및 게시글 연동

- 게시글 작성/수정 화면에서 DB에 등록된 마라톤 대회를 선택 상자로 제공합니다. 별도 검색 기능은 없으며, 대회 연결은 선택 사항입니다.
- 선택하지 않으면 `board_posts.marathon_id`는 `NULL`로 저장됩니다.
- 대회를 선택하면 서버에서 해당 대회 ID의 존재 여부를 검증한 후 게시글에 저장합니다.
- 게시글 목록과 상세 조회는 `marathons`를 `LEFT JOIN`하여 대회명, 개최일, 지역/장소, 공식 홈페이지 URL을 `marathonSummary`로 반환합니다.
- 게시글 수정 화면에서 연결 대회를 변경하거나 `대회와 연결하지 않음`을 선택해 연결을 해제할 수 있습니다.

마라톤 선택 목록 API:

- `GET /api/marathons/options` — 전체 마라톤 선택 목록(이름, 개최일, 위치, 공식 홈페이지). 검색 파라미터 없이 목록을 반환합니다.

마라톤 연결은 nullable 관계로 유지하며, 기존 게시글과 회원 데이터는 삭제하지 않습니다.

## API 목록

### 회원 API (기존 기능 재사용)

- `GET /api/members/session`
- `POST /api/members/login`
- `POST /api/members/signup`
- `POST /api/members/logout`

회원 API의 요청 형식과 CSRF 토큰 규약은 기존 구현을 유지합니다.

### 커뮤니티 API

| Method | Endpoint | 설명 | 인증 |
|---|---|---|---|
| GET | `/api/marathons/options` | 게시글 작성/수정용 마라톤 선택 목록 | 불필요 |
| GET | `/api/community/posts` | 게시글 목록, 지역 필터, 검색, 페이지 | 불필요 |
| GET | `/api/community/posts/{postId}` | 게시글 상세 및 조회수 증가 | 불필요 |
| POST | `/api/community/posts` | 게시글 작성 | 필요 |
| PUT | `/api/community/posts/{postId}` | 게시글 수정 | 작성자 본인 |
| DELETE | `/api/community/posts/{postId}` | 게시글 삭제 | 작성자 본인 |

게시글 작성 요청 JSON은 `region`, `title`, `content`, `marathonId`를 받습니다. `marathonId`는 생략하거나 `null`로 보내면 대회와 연결하지 않습니다. 숫자 ID를 보내면 서버가 실제 대회 존재 여부를 검증합니다. 수정 요청에서도 `marathonId: null`을 보내 연결을 해제할 수 있습니다.

쓰기 API는 기존 `/api/members/session`에서 발급받은 `csrf` 값을 `X-CSRF-Token` 헤더로 전달합니다. 세션 쿠키를 사용하므로 프론트엔드 요청은 `credentials: 'same-origin'`으로 전송합니다.

## 후속 개발 범위

다음 기능은 현재 구현 범위에 포함되지 않았으며 별도 작업이 필요합니다.

- 마라톤 코스 지도 및 지도 시각화
- 완주 이력 및 회원 칭호
- 관련 게시글 AI 요약
- 댓글 및 좋아요
