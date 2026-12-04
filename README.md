# EnjoyTrip

EnjoyTrip은 한국관광공사 TourAPI로 국내 관광지를 검색하고, AI로 관광지 소개를 읽고, Q&A 게시판에서 여행 질문과 답글을 나누는 서비스입니다. Vue SPA가 화면을 제공하고 Spring Boot가 관광지·회원·채팅·게시판 API를 제공합니다.

## 주요 기능

| 기능 | 화면 | 동작 |
| --- | --- | --- |
| 관광지 탐색 | `/search` | 지역과 유형으로 관광지를 검색하고 결과를 카드로 표시합니다. |
| 회원 | 탐색 및 Q&A 화면 하단 | 회원가입, 로그인, 로그아웃을 지원합니다. Spring 세션으로 로그인 상태를 유지합니다. |
| AI 여행 채팅 | `/ai-chat` | 지역별 관광지 목록을 조회하거나 관광지 ID로 상세 정보를 조회합니다. 상세 정보에 소개 원문이 있으면 Spring AI가 요약합니다. |
| Q&A | `/qna` | 질문 목록·상세·답글은 누구나 볼 수 있습니다. 로그인 회원은 질문과 답글을 등록할 수 있고, 질문 작성자는 자신의 글을 수정·삭제할 수 있습니다. 질문을 삭제하면 해당 답글도 함께 삭제됩니다. |

회원 정보 조회·수정·탈퇴 및 비밀번호 재설정은 백엔드 API에서 제공됩니다. 개발 환경에서 비밀번호 재설정 코드는 이메일 대신 서버 작업 디렉터리의 `resetbox-dir/`에 저장됩니다.

## 기능별 화면

### 여행지 탐색

제주 지역에서 관광지 유형을 선택해 검색한 결과입니다.

![제주 관광지 검색 조건과 결과 카드](docs/images/search.png)

### AI 여행 채팅

제주 관광지의 소개와 주소를 요청한 화면입니다.

![제주 관광지 질문과 EnjoyTrip AI 답변](docs/images/ai-chat.png)

### Q&A 게시판

캡처용 예시 데이터로 여행 질문 3건과 제주 코스 질문에 달린 답글 2건을 등록했습니다.

![제주, 부산, 경주 여행 질문이 등록된 Q&A 목록](docs/images/qna-list.png)

![제주 동쪽 당일 코스 질문과 두 회원의 답글](docs/images/qna-detail.png)

## 기술 스택

- 프런트엔드 · Vue 3, Vue Router, Vite, Axios, pnpm
- 백엔드 · Java 25, Spring Boot 4.1.2, Spring MVC, Spring AI, MyBatis, Maven Wrapper
- 데이터베이스 · MySQL
- 외부 서비스 · 한국관광공사 국문 관광정보 서비스, OpenAI 또는 호환 게이트웨이

## 로컬 실행

JDK 25, Node.js 22.18 이상인 22.x 또는 24.12 이상, pnpm, MySQL을 준비합니다. 아래 명령은 Windows PowerShell 기준입니다.

### 1. MySQL과 환경 변수 준비

MySQL을 실행하고 관리자 계정으로 다음 SQL을 실행합니다. 아래 접속 정보는 프로젝트의 로컬 개발 기본값입니다.

```sql
CREATE DATABASE IF NOT EXISTS ssafy_gear
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'ssafy'@'localhost' IDENTIFIED BY 'ssafy';
GRANT ALL PRIVILEGES ON ssafy_gear.* TO 'ssafy'@'localhost';
```

Spring Boot는 실행할 때 [schema.sql](src/main/resources/schema.sql)을 적용해 필요한 테이블을 생성합니다. MySQL 접속 주소와 계정 기본값은 [application.properties](src/main/resources/application.properties)에서 확인할 수 있습니다.

저장소 루트에서 [환경 변수 예시](.env.example)를 복사합니다. 기존 `.env`가 있다면 그 파일에 값을 설정하세요.

```powershell
Copy-Item .env.example .env
```

| 변수 | 용도 |
| --- | --- |
| `TOUR_API_KEY` | 공공데이터포털에서 발급받은 관광공사 API 인증키(Decoding) |
| `OPENAI_API_KEY` | Spring AI에 연결할 모델 제공자의 API 키 |
| `OPENAI_BASE_URL` | 커스텀 게이트웨이 주소. 게이트웨이가 `/v1/chat/completions`를 사용하는 경우 기본 주소는 `/v1`까지 입력합니다. |

### 2. Spring Boot 실행

저장소 루트에서 실행합니다.

```powershell
.\mvnw.cmd spring-boot:run
```

- [Swagger UI](http://localhost:8080/swagger-ui.html)
- [OpenAPI JSON](http://localhost:8080/v3/api-docs)

### 3. Vue 개발 서버 실행

새 터미널에서 실행합니다.

```powershell
cd frontend
pnpm install --frozen-lockfile
pnpm dev
```

[Vue 개발 서버](http://localhost:5173)를 열면 관광지 탐색 화면이 나옵니다. [Vite 설정](frontend/vite.config.js)이 브라우저의 `/api/*`와 `/ai/*` 요청을 `localhost:8080`의 Spring Boot로 전달합니다.

AI 채팅은 **서울 관광지 목록을 보여줘**로 먼저 관광지 조회를 확인할 수 있습니다. 목록에 나온 실제 ID로 **ID 번호 소개해 줘**를 입력하면 상세 조회가 실행되고, 소개 원문이 있는 관광지는 AI 요약을 요청합니다.

## 프로젝트 구조

| 경로 | 역할 |
| --- | --- |
| `frontend/src/views/` | 홈·회원, 여행지 탐색, AI 채팅, Q&A 화면 |
| `frontend/src/router/`, `frontend/src/composables/` | Vue 라우팅과 회원 세션 상태 |
| `frontend/restapi/index.js` | `/api`를 사용하는 공통 Axios 인스턴스 |
| `src/main/java/com/enjoytrip/web/controller/` | Spring MVC 진입점과 HTTP 응답 |
| `src/main/java/com/enjoytrip/web/service/`, `planner/`, `tool/` | 회원 로직, TourAPI 연동, 채팅 요청 분류 및 관광지 조회 |
| `src/main/java/com/enjoytrip/web/repository/`, `dao/` | 회원 저장소와 MyBatis 매퍼 |
| `src/main/resources/` | 애플리케이션 설정, DB 스키마, MyBatis XML, AI 프롬프트 |
| `src/main/webapp/WEB-INF/views/`, `src/main/resources/static/` | 기존 JSP 홈과 정적 채팅 화면 |

## API 요약

| 메서드 | 경로 | 용도 |
| --- | --- | --- |
| GET | `/api/tour/{operation}` | 관광지 조회. `areaBasedList2`로 지역별 목록을 조회합니다. |
| GET | `/api/members/session`, `/api/members/me` | 세션·CSRF 토큰 또는 로그인 회원 정보 조회 |
| POST | `/api/members/{action}` | `signup`, `login`, `logout`, `update`, `delete`, `password-request`, `password-reset` |
| POST | `/ai/chat` | `{"message":"..."}`를 받아 `{"answer":"..."}` 반환 |
| GET, POST | `/api/qna` | 질문 목록 조회, 질문 등록 |
| GET, PUT, DELETE | `/api/qna/{id}` | 질문 상세 조회, 수정, 삭제 |
| GET, POST | `/api/qna/{id}/replies` | 답글 목록 조회, 답글 등록 |

Swagger 등에서 회원과 Q&A의 변경 API를 직접 호출할 때는 `GET /api/members/session`에서 받은 `csrf`를 `X-CSRF-Token` 헤더에 담고 같은 세션 쿠키를 사용합니다. 로그인이나 회원가입으로 세션이 바뀌면 토큰을 다시 조회합니다.

## 빌드 및 테스트

```powershell
# 저장소 루트
.\mvnw.cmd test

# 프런트엔드
cd frontend
pnpm build
```

Vue 빌드 결과는 `frontend/dist/`에 생성됩니다.
