# 런슐랭 (Runchelin)

**달리는 여행자를 위한 마라톤 안내서**

런슐랭은 지역별 대회를 찾고, 코스와 참가비를 비교하고, 먼저 달린 러너의 경험을 읽을 수 있는 서비스입니다. 커뮤니티에 대회를 연결해 여행기를 쓰면 해당 대회의 러너 리뷰에도 함께 표시됩니다.

[주요 기능](#주요-기능) · [실행 방법](#실행-방법) · [프로젝트 구조](#프로젝트-구조) · [주요 API](#주요-api) · [테스트](#테스트)

![런슐랭 홈에서 지역을 선택하고 대회 일정과 장소를 확인하는 화면](docs/images/runchelin-home.png)

> 모든 화면은 [런슐랭 배포 사이트](https://runchelin.duckdns.org/)에서 캡처했습니다. 대회 목록과 리뷰 수는 조회 시점에 따라 달라질 수 있습니다.

## 주요 기능

| 화면 | 할 수 있는 일 |
| --- | --- |
| 홈 `/` | 지역을 선택해 대회 날짜와 장소를 확인하고 관심 있는 대회의 상세 페이지로 이동합니다. |
| 대회 상세 `/marathons/:id` | 개최 일정, 접수 기간, 장소, 공식 사이트를 확인합니다. 종목을 선택하면 참가비와 공개된 코스 경로를 볼 수 있습니다. |
| 러너 리뷰 `/marathons/:id/reviews` | 대회에 연결된 여행기를 모아 읽고 새 리뷰를 작성합니다. AI 요약은 전체 리뷰 화면에서 **1건부터**, 대회 상세 화면에서 **4건부터** 볼 수 있습니다. |
| 여행기 `/community` | 지역과 제목·본문 키워드로 글을 찾습니다. 로그인하면 글을 쓰고 본인 글을 수정하거나 삭제할 수 있습니다. |
| 계정 `/signup`, `/account` | 회원가입, 로그인, 회원 정보 수정, 비밀번호 재설정, 탈퇴를 지원합니다. |

### 마라톤 대회 상세

[제17회 대한경제 마라톤대회](https://runchelin.duckdns.org/marathons/249) 화면입니다. 왼쪽에서 일정과 장소, 접수 상태를 확인하고 종목을 선택하면 오른쪽에서 해당 코스와 대회 참가 후기를 볼 수 있습니다.

![제17회 대한경제 마라톤대회의 종목별 참가비, 코스 안내, AI 리뷰 요약](docs/images/runchelin-detail.png)

### 코스 지도

지도를 확대하거나 이동해 경로를 살펴보고 **경로 맞춤**을 누르면 전체 코스가 다시 보입니다. 아래는 10km 종목을 선택한 화면입니다. 공식 안내도를 바탕으로 복원한 미검증 경로이므로 실제 거리와 동선은 대회 공식 안내를 확인하세요.

![상암동 월드컵공원 일대의 코스 경로와 출발 지점을 표시한 지도](docs/images/runchelin-course.png)

### 러너 리뷰와 커뮤니티

[러너 리뷰](https://runchelin.duckdns.org/marathons/249/reviews)에서는 한 대회에 연결된 후기와 AI 요약을 함께 읽을 수 있습니다. [러너들의 여행기](https://runchelin.duckdns.org/community)에서는 여러 대회의 참가 경험을 지역이나 키워드로 찾아볼 수 있습니다.

| 러너 리뷰 | 커뮤니티 |
| --- | --- |
| [![대한경제 마라톤대회의 AI 요약과 참가 후기 9건](docs/images/runchelin-reviews.png)](docs/images/runchelin-reviews.png) | [![러너들의 여행기 지역 필터, 검색창과 게시글 목록](docs/images/runchelin-community.png)](docs/images/runchelin-community.png) |

### AI 대회 추천

[런슐랭 가이드](frontend/src/views/AIChatView.vue)에서 원하는 지역이나 거리를 입력해 대회를 찾고, 참가 후기나 두 대회의 차이를 물어볼 수 있습니다. 같은 대화에서 조건을 추가해 후보를 좁힐 수도 있습니다.

![런슐랭 가이드의 대회 추천·후기 요약·대회 비교 예시와 질문 입력창](docs/images/runchelin-guide.png)

예를 들어 `/ai-chat`에서 “부산에서 하는 마라톤”을 물은 뒤 “그중 10km 코스가 있는 대회는?”이라고 이어서 질문해 보세요. 결과는 등록된 대회와 리뷰에 따라 달라집니다.

### 여행기가 대회 리뷰로 연결되는 과정

```mermaid
flowchart LR
    A[로그인 후 여행기 작성] --> B{대회 선택}
    B -->|선택 안 함| C[지역 커뮤니티에 게시]
    B -->|선택함| D[대회 ID와 함께 저장]
    D --> C
    D --> E[대회별 러너 리뷰에 표시]
    E -->|리뷰 1건 이상| G[전체 리뷰 화면에서 AI 요약 제공]
    E -->|리뷰 4건 이상| F[상세 화면에서 AI 요약 제공]
```

대회별 전체 리뷰 화면에서 리뷰 쓰기를 누르면 해당 대회가 미리 선택됩니다. 글을 수정할 때 대회를 바꾸거나 연결을 해제할 수 있습니다. 연결을 해제해도 커뮤니티 글은 유지됩니다.

## 실행 방법

전체 서비스를 한 번에 띄우려면 **Docker Compose**, Vue와 Spring Boot를 각각 수정하면서 개발하려면 **로컬 개발** 절차를 따릅니다. 모든 명령은 저장소 루트에서 시작합니다.

### 공통 설정

루트에 `.env`가 없으면 [.env.example](.env.example)을 복사합니다. 기존 파일이 있다면 필요한 항목만 추가합니다.

```powershell
if (!(Test-Path .env)) { Copy-Item .env.example .env }
```

| 환경 변수 | 설정 방법 |
| --- | --- |
| `OPENAI_API_KEY` | Spring AI가 사용할 키를 입력합니다. 빈 값이면 AI 클라이언트 초기화 또는 요청이 실패할 수 있습니다. |
| `OPENAI_BASE_URL` | 사용하는 API 또는 교육용 게이트웨이의 기본 URL을 입력합니다. Compose의 기본값은 `https://api.openai.com/v1`입니다. |
| `TOUR_API_KEY` | 별도 관광 API를 사용할 때 한국관광공사 서비스 키를 입력합니다. |

AI 모델과 DB 연결 기본값은 [application.properties](src/main/resources/application.properties)에서 확인할 수 있습니다. 실제 키와 비밀번호가 들어 있는 `.env`는 커밋하지 않습니다.

### Docker Compose로 실행

Docker 엔진과 Compose 플러그인을 준비하고 호스트의 80번 포트가 비어 있는지 확인합니다. 루트 `.env`에 다음 항목을 추가하고 두 비밀번호를 각각 바꿉니다.

```dotenv
MYSQL_DATABASE=ssafy_gear
MYSQL_USER=runchelin
MYSQL_PASSWORD=replace_with_app_password
MYSQL_ROOT_PASSWORD=replace_with_root_password
```

```sh
docker compose config --quiet
docker compose up -d --build
docker compose ps
```

MySQL이 준비되고 Spring Boot가 기동되면 [http://localhost](http://localhost)를 엽니다. Nginx가 Vue 정적 파일을 제공하고 `/api/`와 `/ai/` 요청을 백엔드로 전달합니다.

- **첫 실행** 시 빈 MySQL 볼륨에 스키마와 대회 3개, 종목 11개가 자동 등록됩니다. 기존 볼륨에는 초기화 SQL이 다시 적용되지 않습니다.
- **기동 확인**은 `docker compose logs --tail=100 backend db`로 합니다.
- **종료**는 `docker compose down`을 사용합니다. DB 볼륨은 유지됩니다.

### 로컬 개발

JDK 25, Node.js 22와 npm, MySQL 8.0을 준비합니다. Maven은 저장소의 Wrapper를 사용합니다.

**1. MySQL 연결 설정**

MySQL에서 `ssafy_gear` 데이터베이스와 테이블 생성·변경 및 데이터 읽기·쓰기 권한이 있는 계정을 준비합니다. [schema.sql](src/main/resources/schema.sql)이 `USE ssafy_gear`를 실행하므로 DB 이름을 맞춰 주세요. 루트 `.env`에 로컬 접속 정보를 추가합니다.

```dotenv
DB_URL=jdbc:mysql://localhost:3306/ssafy_gear?serverTimezone=UTC&createDatabaseIfNotExist=true
DB_USERNAME=runchelin
DB_PASSWORD=replace_with_app_password
```

**2. 첫 번째 터미널에서 백엔드 실행**

```powershell
.\mvnw.cmd spring-boot:run
```

macOS와 Linux에서는 `./mvnw spring-boot:run`을 사용합니다. 로컬 실행 시 Spring Boot가 시작할 때 스키마를 적용합니다. [대회 목록 API](http://localhost:8080/api/marathons/options)가 빈 배열을 반환하면 대회 데이터가 없는 상태입니다.

**3. 새 로컬 DB에 샘플 등록**

샘플이 필요하면 저장소 루트에서 `mysql -u runchelin -p ssafy_gear`로 접속한 뒤 아래 명령을 **한 번만** 실행합니다. 중복 삽입 방지 처리가 없으므로 Compose로 초기화한 DB에는 실행하지 않습니다.

```sql
SOURCE src/main/resources/marathonSampleData.sql;
```

**4. 두 번째 터미널에서 프런트엔드 실행**

```sh
cd frontend
npm ci
npm run dev
```

[http://localhost:5173](http://localhost:5173)에서 대회를 선택하고 종목별 참가비를 확인합니다. [Vite](frontend/vite.config.js)가 `/api`와 `/ai/` 요청을 로컬 백엔드의 8080번 포트로 전달합니다.

### Spring Boot에서 Vue 빌드 결과 제공

프런트엔드 의존성을 설치한 뒤 기존 백엔드를 종료하고 루트에서 실행합니다.

```powershell
npm --prefix frontend run build
.\mvnw.cmd spring-boot:run
```

Vite가 `src/main/resources/static/`에 빌드 결과를 생성하고 [HomeController](src/main/java/com/enjoytrip/web/controller/HomeController.java)가 등록된 화면 경로를 `/index.html`로 전달합니다. [http://localhost:8080](http://localhost:8080)에서 확인합니다. 현재 `/signup`은 이 컨트롤러에 등록되지 않아 직접 접속하거나 새로고침하면 404가 발생할 수 있습니다.

## 프로젝트 구조

| 영역 | 기술과 역할 |
| --- | --- |
| [프런트엔드](frontend/src/) | Vue 3, Vue Router 4, Vite로 화면 구성. [router.js](frontend/src/router.js)에서 활성 경로와 로그인 필요 여부 관리 |
| [백엔드](src/main/java/com/enjoytrip/web/) | Java 25, Spring Boot 4, Spring MVC로 REST API 제공. Spring AI로 대회 추천·비교 및 리뷰 요약 처리 |
| [데이터 계층](src/main/resources/mappers/) | MyBatis와 MySQL 8.0으로 회원, 여행기, 대회, 종목, 리뷰 요약 관리 |
| [코스 지도](frontend/src/components/MarathonCourseMap.vue) | Leaflet과 OpenStreetMap을 사용해 종목과 일치하는 공개 GeoJSON 경로 표시 |
| [배포](docker-compose.yml) | [Dockerfile](Dockerfile)로 Vue와 Spring Boot WAR를 빌드하고 [Nginx](deploy/nginx/default.conf)로 화면과 API 제공 |

### 대회와 리뷰 데이터

```mermaid
erDiagram
    members o|--o{ board_posts : writes
    marathons o|..o{ board_posts : links
    marathons o|--o{ marathon_courses : offers
    marathons ||--o| marathon_review_summaries : caches
```

- `board_posts.marathon_id`는 선택값입니다. DB 외래 키가 없어 저장할 때 서비스에서 대회 존재 여부를 검사합니다. 조회할 때는 `LEFT JOIN`으로 대회가 없는 글도 함께 가져옵니다.
- `marathon_courses`에는 종목명, 유형, 참가비를 저장합니다. 지도 경로는 [공개 코스 목록](frontend/public/courses/published-courses.json)과 GeoJSON 파일에서 읽습니다. 종목이 등록돼 있어도 일치하는 경로가 없으면 지도에 코스가 표시되지 않습니다.
- `marathon_review_summaries`는 대회별 리뷰 해시와 요약 결과를 저장합니다. 리뷰 내용이 같으면 이전 결과를 재사용합니다.
- 로컬 시작 시 `CREATE TABLE IF NOT EXISTS`로 누락된 테이블을 생성합니다. 기존 테이블 변경은 별도 마이그레이션이 필요하며, [BoardSchemaMigration](src/main/java/com/enjoytrip/web/config/BoardSchemaMigration.java)은 게시글의 대회 연결 컬럼과 인덱스를 보완합니다.

## 주요 API

| 메서드 | 경로 | 용도 |
| --- | --- | --- |
| GET | `/api/marathons/options` | 홈과 글 작성 화면의 대회 목록 |
| GET | `/api/marathons/search?name=경주` | 대회명 검색 |
| GET | `/api/marathons/{id}` | 대회 정보와 종목별 참가비 |
| GET | `/api/marathons/{id}/reviews?page=1` | 대회에 연결된 여행기 목록 |
| POST | `/ai/marathons/chat` | `message`와 선택 항목인 `conversationId`로 추천·비교·후기 질문 |
| POST | `/ai/marathons/{id}/reviews/summary` | 대회 리뷰 요약과 긍정·부정 의견 조회 |

<details>
<summary>회원 및 커뮤니티 API 상세</summary>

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

글을 작성하거나 수정할 때 `marathonId`에 대회 ID를 전달합니다. `null`로 보내면 대회를 연결하지 않거나 기존 연결을 해제합니다. 커뮤니티 쓰기 요청에는 세션 쿠키와 `X-CSRF-Token`이 필요합니다.

</details>

## 배포

### 운영 환경

Oracle Cloud VM에 Docker 기반으로 서비스를 배포합니다.

| 항목 | 구성 |
| --- | --- |
| 클라우드 | Oracle Cloud Infrastructure (Osaka Region) |
| 인스턴스 | VM.Standard.E3.Flex |
| 서버 사양 | 1 OCPU / 4GB RAM |
| 운영체제 | Ubuntu 24.04 LTS (64-bit) |
| 컨테이너 관리 | Docker Engine, Docker Compose |
| 웹 서버 | Nginx |
| 애플리케이션 | Spring Boot 4, Java 25 |
| 데이터베이스 | MySQL 8.0 |
| 공개 접속 주소 | [http://129.225.219.198](http://129.225.219.198) |

### 서비스 구성

Docker Compose로 Nginx, Spring Boot, MySQL 컨테이너를 실행합니다.

| 컨테이너 | 역할 | 포트 |
| --- | --- | --- |
| `marathon-nginx` | Vue 정적 파일 제공 및 API 프록시 | 80 |
| `marathon-backend` | Spring Boot REST API 및 AI 기능 | 8080 (내부 통신) |
| `marathon-db` | MySQL 데이터베이스 | 3306 (내부 통신) |

- **Nginx** — Vue 빌드 결과물을 제공하며 `/api/`, `/ai/`, `/v3/api-docs`, `/swagger-ui/` 요청을 Spring Boot로 전달합니다.
- **Spring Boot** — MyBatis를 통해 MySQL에 접근하며 DB 주소는 Docker Compose 내부 네트워크의 `db` 서비스명을 사용합니다.
- **MySQL** — Docker Named Volume인 `mysql_data`에 데이터를 저장하여 컨테이너 재생성 이후에도 데이터를 유지합니다.

외부에서는 Nginx의 80번 포트로 서비스에 접근합니다. SSH 22번 포트는 허용된 클라이언트 IP로 제한하며, MySQL 3306번과 Spring Boot 8080번 포트는 외부에 공개하지 않습니다.

### 환경 변수 및 보안

프로젝트 루트에 `.env` 파일을 생성하고 운영 환경에 필요한 값을 설정합니다.

| 환경 변수 | 용도 |
| --- | --- |
| `MYSQL_DATABASE` | MySQL 데이터베이스 이름 |
| `MYSQL_USER` | 애플리케이션 DB 계정 |
| `MYSQL_PASSWORD` | 애플리케이션 DB 비밀번호 |
| `MYSQL_ROOT_PASSWORD` | MySQL 관리자 비밀번호 |
| `OPENAI_API_KEY` | Spring AI API 인증 키 |
| `OPENAI_BASE_URL` | AI API 기본 URL |
| `TOUR_API_KEY` | 한국관광공사 API 인증 키 |

실제 비밀번호와 API 키가 포함된 `.env`는 Git에 커밋하지 않습니다. `.gitignore`에 등록하고 서버에서는 파일 접근 권한을 제한합니다.

```bash
chmod 600 .env
```

애플리케이션은 `marathon_app` 계정으로 MySQL에 접근하며, DB 접속 정보는 Docker Compose 환경 변수를 통해 전달합니다.

### 최초 DB 초기화

MySQL 컨테이너는 데이터 볼륨이 비어 있는 최초 실행 시 `/docker-entrypoint-initdb.d/`에 등록된 SQL 파일을 순서대로 실행합니다.

| 순서 | SQL 파일 | 작업 내용 |
| --- | --- | --- |
| 01 | `src/main/resources/schema.sql` | 데이터베이스 및 테이블 생성 |
| 02 | `docs/marathon-data-2027.sql` | 2027년 대회 데이터 26개 및 코스 66개 등록 |
| 03 | `docs/marathon-data-test.sql` | 개발용 대회 280개 및 코스 718개 등록 |
| 04 | `docs/marathon-review-test.sql` | 개발용 가상 후기 500건 등록 |

현재 초기 데이터 적재 결과는 다음과 같습니다.

| 데이터 | 등록 건수 |
| --- | ---: |
| 마라톤 대회 | 306개 |
| 마라톤 종목 및 코스 | 784개 |
| 개발용 가상 후기 | 500건 |

초기화 SQL은 MySQL 데이터 디렉터리가 비어 있을 때만 실행됩니다. 기존 데이터 볼륨이 존재하면 컨테이너를 재시작하거나 재생성해도 초기화 SQL은 다시 실행되지 않습니다.

초기화 스크립트는 `docker-compose.yml`의 `db.volumes`에서 관리합니다. 초기 데이터 구성 변경 시 실행 순서와 중복 데이터 발생 여부를 확인해야 합니다.

### 배포 및 업데이트

현재 배포는 Git 저장소의 `master` 브랜치에 반영된 코드를 운영 서버에서 가져온 뒤 Docker 이미지를 재빌드하는 방식으로 진행합니다.

**1. 운영 서버 접속**

```bash
ssh -i <SSH_개인키_경로> ubuntu@129.225.219.198
```

**2. 프로젝트 디렉터리 이동 및 변경사항 확인**

```bash
cd ~/springproject2

git status --short
```

서버에서 별도로 수정한 파일이 있는지 확인합니다. 미커밋 변경사항이 있다면 원격 변경사항과 충돌하지 않도록 먼저 처리합니다.

**3. master 브랜치 최신 커밋 반영**

```bash
git pull --ff-only origin master
```

**4. Backend 및 Nginx 이미지 재빌드 및 컨테이너 갱신**

```bash
sudo docker compose up -d --build backend nginx
```

Dockerfile의 멀티 스테이지 빌드를 통해 Vue 프로젝트를 빌드하고 Spring Boot WAR 및 Nginx 이미지를 생성합니다. 변경된 이미지로 애플리케이션 컨테이너를 갱신합니다.

**5. 배포 상태 확인**

```bash
sudo docker compose ps
```

서비스 로그 확인:

```bash
sudo docker compose logs --tail=100 backend nginx
```

DB 로그 확인:

```bash
sudo docker compose logs --tail=100 db
```

배포 후 [https://runchelin.duckdns.org/](https://runchelin.duckdns.org/)에 접속하여 서비스 동작을 확인합니다.

### 운영 DB 데이터 변경

운영 DB의 데이터 변경은 애플리케이션 배포와 분리하여 수동으로 수행합니다.

- 데이터 변경 SQL은 Git 저장소에서 파일로 관리하여 변경 내용과 실행 목적을 추적합니다.
- 운영 적용 전 SQL을 개발 환경에서 검증하고, 대상 데이터와 예상 영향 건수를 확인합니다.
- 운영 DB 변경은 담당자가 SQL 내용을 검토한 후 직접 실행합니다.
- 실행 완료 후 변경된 데이터와 영향 행 수를 확인하고 실행 이력을 기록합니다.
- 이미 실행한 SQL을 무분별하게 재실행하지 않으며, 수정이 필요한 경우 별도의 변경 SQL을 작성합니다.

운영 DB의 SQL 실행은 서버의 MySQL 컨테이너 내부에서 수행합니다.

```bash
# 프로젝트 루트에서 실행
sudo docker exec -i marathon-db sh -c \
'exec mysql --default-character-set=utf8mb4 -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE"' \
< ./docs/<SQL_파일명>.sql
```

MySQL에 직접 접속하여 데이터를 조회할 때는 다음 명령을 사용합니다.

```bash
sudo docker exec -it marathon-db sh -c \
'exec mysql -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE"'
```

접속 후 일반적인 SQL 문으로 데이터를 조회하고, `exit`으로 종료합니다.

### HTTPS 보안 연결

- **HTTPS 및 인증서 갱신**: DuckDNS 도메인(`runchelin.duckdns.org`)을 OCI 공인 IP에 연결하고 Let's Encrypt 인증서를 적용했으며, systemd Timer와 Certbot을 통해 매일 인증서 갱신 여부를 확인하고 갱신 시 Nginx를 자동 Reload하도록 구성했다.

### Oracle Cloude Infrastructure (OCI)를 활용한 DB 백업 시스템 구축

- **DB 자동 백업**: MySQL 논리 백업을 매일 03:00(KST) 수행하고, 로컬 7일·OCI Object Storage 30일 보관 및 SHA-256 무결성 검증과 별도 DB 복원 테스트를 구성.
- OCI object storage에 30일 원격 보관 시 OCI의 Instance Principle 자동 인증 사용
- OCI Lifecycle Policy 활용하여 30일마다 백업 파일 원격 자동 정리

### 데이터 영속성 및 주의사항

- **DB 데이터 유지** — MySQL 데이터는 `mysql_data` Named Volume에 저장됩니다. 일반적인 컨테이너 재시작이나 애플리케이션 재배포로 데이터가 삭제되지 않습니다.
- **DB 초기화 SQL** — 최초 볼륨 생성 시에만 실행됩니다. 기존 DB에 신규 SQL을 반영하려면 별도의 수동 실행이 필요합니다.
- **DB 전체 초기화 주의** — `docker compose down -v`는 컨테이너뿐 아니라 Named Volume도 삭제하므로 기존 DB 데이터가 모두 제거됩니다. 일반적인 배포 과정에서는 사용하지 않습니다.
- **DB와 애플리케이션 분리 배포** — 일반적인 애플리케이션 업데이트에서는 `backend`, `nginx`만 재빌드하고 갱신합니다. DB 컨테이너와 데이터 볼륨은 유지합니다.

### 중앙 로그 수집 및 모니터링
- **로그 수집**: Docker의 Nginx, Spring Boot, MySQL 컨테이너 로그를 systemd-journald로 통합 관리.
- **중앙 로그 관리**: Grafana Alloy를 systemd 서비스로 실행하여 로그를 Grafana Cloud Loki로 전송하고, 서비스별 라벨(`nginx`, `backend`, `mysql`)로 구분.
- **로그 보관 정책**: journald 최대 200MB 및 14일 보관 제한 적용, Grafana Cloud에서 중앙 로그 조회 및 분석 지원.

## 테스트

프런트엔드 의존성을 설치한 후 루트에서 실행합니다. 백엔드 테스트는 JDK 25가 필요합니다.

| 범위 | 명령 |
| --- | --- |
| Spring Boot 컨트롤러·서비스 등 | `.\mvnw.cmd test` 또는 `./mvnw test` |
| Vue 화면 및 컴포넌트 | `npm --prefix frontend test` |
| 공개 코스 데이터 생성 스크립트 | `node --test frontend/scripts/build-published-courses.test.mjs` |

**화면에서 연동 확인하기**
로그인 후 여행기를 작성하면서 대회를 선택합니다. 해당 대회의 전체 리뷰에 글이 나타나는지 확인합니다. 글 수정 화면에서 대회 연결을 해제한 뒤 커뮤니티에는 글이 남고 대회 리뷰에서만 사라지는지 확인합니다.

### 코스 데이터 검증

Vite 개발 서버를 실행한 뒤 [코스 검증 페이지](http://localhost:5173/course-review.html)에서 원본 경로를 확인합니다. 공개용 데이터를 다시 생성할 때는 루트에서 `npm --prefix frontend run sync:courses`를 실행합니다.

- [코스 데이터와 출처](docs/marathon-course-data.md)
- [검증 페이지 실행과 결과 내보내기](docs/marathon-course-review.md)

## 현재 화면에 연결되지 않은 API

아래 API는 백엔드에 남아 있습니다. 현재 Vue 라우터에는 QnA와 관광 검색 화면이 등록되어 있지 않습니다. `/ai-chat` 화면은 마라톤 전용 `/ai/marathons/chat`을 호출합니다.

<details>
<summary>QnA · 관광 정보 · 여행 채팅 API 상세</summary>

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

여행 채팅은 `message`를 받아 관광지 탐색 도구와 Spring AI로 답변을 생성합니다. 응답 형식은 `{ "answer": "..." }`입니다.

</details>

## 향후 개발 검토 사항

- **커뮤니티** — 댓글과 좋아요, 일반 게시글 목록의 대회별 필터
- **러너 프로필** — 완주 이력과 회원 칭호
- **계정** — 개발용 `resetbox-dir` 파일 저장 방식을 실제 비밀번호 재설정 이메일 발송으로 전환
- **데이터 관리** — 기존 게시글의 연결 상태를 점검한 뒤 `board_posts.marathon_id` 외래 키 도입 검토
- **화면 구성** — QnA·관광 검색·여행 채팅 화면의 연결 여부와 미사용 라우터 정리 범위 결정

## 마라톤 시리즈와 연도별 상세 조회

MySQL 8에서 `src/main/resources/schema.sql`을 적용하고 다음 순서로 개발 데이터를 적재한다.
기존 개발 DB에 기본 데이터가 이미 있다면 2번부터 진행한다.

1. `docs/marathon-data-test.sql` → `docs/marathon-data-2027.sql`
2. `docs/marathon-date-fix.sql` → `docs/marathon-history.sql`
3. `docs/marathon-series.sql` → `docs/marathon-history-check.sql`

새 개발 DB 기준 대회 321건, 2026·2027년 연결 12개, 회차 28건, 4개 연도 연결 2개다.
마지막 이상 조회 결과는 0건이어야 한다. 매핑은 자동 실행되지 않는다.
`OK`는 연결 완료, `MISSING`은 대회 미등록, `CHECK`는 연도나 기존 연결 확인이 필요한 경우다.

새 연결은 후보의 공식 사이트, 주최자, 장소 및 회차를 확인한 뒤 매핑 파일의
`verified_editions` 목록에 시리즈 키, 공통 이름, 연도, 대회 external_id를 추가한다.
기존 연결은 덮어쓰지 않는다. 같은 해의 별도 행사는 시리즈 키를 구분한다.

`GET /api/marathons/{id}`는 `seriesId`, `editionYear`, `previousEdition`, `nextEdition`을 제공한다.
이전·다음 회차에는 `marathonId`, `name`, `year`, `startDate`가 담긴다.
가장 가까운 등록 회차를 반환하므로 직전 연도 리뷰를 표시할 때는 연도를 확인한다.
미연결 대회는 연결 정보가 없고 개최 연도는 시작일에서 가져온다.
테스트 데이터에서 535의 이전 회차는 257, 487의 다음 회차는 551이다.

`GET /api/marathons/{id}/editions`는 현재 회차를 포함해 개최 연도 오름차순으로 반환한다.
미연결 대회는 빈 배열, 없는 대회는 404를 반환한다. 고양 2027은 날짜가 미정이라
`year`만 있고 `startDate`는 null이다. 과거 리뷰와 코스는 다른 회차에 복제하지 않는다.

## 참가자 평가와 이전 회차 리뷰

서버 시작 시 `schema.sql`이 `marathon_review_ratings` 테이블을 생성한다.
기존 후기에는 임의 점수를 채우지 않는다. 시리즈 연결이 완료된 개발 DB에서는
257번 대회에 평가를 남기고 535번 대회 상세에서 이전 회차 요약을 확인할 수 있다.

- 대회 글의 `rating`은 선택 사항이다. 선택하면 입문자, 기록 도전, 경관 세 항목에
  각각 1~5점을 입력한다. 참가 코스와 참가 팁(150자 이내)은 생략할 수 있다.
- 수정 요청에서 평가를 해제하거나 자유게시판으로 전환하면 평점도 삭제된다.
- 상세의 `reviewStats`와 `previousReviewStats`는 각각 이번 회차와 가장 가까운 이전 회차를 집계한다.
  선택한 코스의 후기가 없으면 대회 전체로 표시한다. 인용은 해당 범위의 최신 후기 앞 120자이며
  참가 팁은 팁이 있는 가장 최근 후기에서 가져온다. AI 요약은 해당 회차 전체 후기 4건부터 제공한다.
- 홈의 `previousYearRating`은 직전 연도에 같은 시리즈로 연결된 후기의 세 항목을 동일 비중으로 평균한 값이다.
  전년도 평가가 없으면 정렬 시 뒤에 두고, 동점이면 개최일이 빠른 대회를 먼저 표시한다.

## 러닝 취향

회원가입 2단계에서 원하는 항목만 고르거나 설문을 건너뛸 수 있다.
기존 회원은 로그인 후 상단 이름을 눌러 `/account`에서 취향을 저장한다.
선택 초기화 후 저장하면 취향만 삭제되며 회원의 기본 지역은 유지된다.

- 서버 시작 시 `schema.sql`이 `running_preferences` 테이블을 생성한다.
- `POST /api/members/signup`은 계정 정보와 선택한 취향을 한 트랜잭션으로 저장한다.
- `GET /api/members/preferences`는 본인 설정을 반환한다. 저장된 설정이 없으면 빈 객체를 반환한다.
- `POST /api/members/preferences`는 로그인 세션과 CSRF 토큰을 확인한 뒤 전송한 값으로 전체 설정을 교체한다.
  가입 및 수정 요청은 기존 회원 API와 같은 폼 형식을 사용한다.
- 단일 선택은 `experience`, `courseType`, `preferredRegion`, `goal`이며 선호 지역이 비어 있으면 전국이다.
  중요하게 보는 리뷰 항목은 `beginner`, `personalBest`, `scenery`를 각각 불리언으로 저장한다.

## AI 가이드 맞춤 추천

로그인 후 상단 이름에서 러닝 취향을 저장한 다음 AI 대회 추천 화면의 ‘내 취향으로 추천받기’를 누른다.
기존 채팅 API에 `personalized: true`를 보내면 세션에서 회원과 인증 버전을 확인해 저장된 취향을 조회한다.
일반 질문에서는 AI가 맞춤 추천 도구를 호출할 때 질문에 명시된 지역·거리·날짜·가격을 검색 조건으로 적용한다.

- 개최일이 남은 대회 중 접수 중·접수 예정·접수 일정 미정인 종목을 대상으로 한다. 기본 추천은 대회별 한 종목씩 최대 3곳이다.
- 직접 지정하지 않은 지역·거리의 취향 일치 개수, 이전 회차 가중 평점, 개최일 빠른 순으로 정렬한다.
  수도권은 서울·경기·인천을 포함한다. 일치하지 않는 후보는 대안이라고 표시한다.
- 같은 시리즈에서 최근 종료된 회차의 동일 코스 평가를 사용한다. 코스 평가가 없으면 전체 평가를 사용하고
  출처 연도, 코스 범위, 평가 수를 표시한다. 평점이 없으면 같은 일치 개수 안에서 뒤로 보낸다.
- 세 평점 가중치는 기본 1, 중요 항목에 2 추가, 목표에 해당하는 항목에 1 추가한다.
  완주·기록·여행은 각각 입문자·기록 도전·경관에 해당한다. 입문 또는 1년 미만이면 입문자에 1을 더한다.
  대화에서 평가 항목을 명시하면 해당 항목만 동일 비중으로 사용한다.
- 맞춤 추천 버튼은 서버에서 먼저 후보를 확정한다. AI 설명 생성이 실패해도 근거가 담긴 카드를 제공한다.
