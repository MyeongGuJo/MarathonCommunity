# EnjoyTrip - JDBC에서 Spring Boot + MyBatis로 마이그레이션

## 1. 프로젝트 개요

기존 Servlet/JDBC 기반으로 구현한 EnjoyTrip 프로젝트의 데이터 접근 계층을 MyBatis로 전환하고, Spring Boot 기반의 애플리케이션 구조로 리팩토링했습니다.

기존 MVC 구조를 유지하면서 각 계층의 책임을 명확하게 분리하고, Spring Container를 활용한 의존성 주입 구조로 변경했습니다.

### 주요 변경 사항

- JDBC 기반 데이터 접근을 MyBatis Mapper 방식으로 전환
- DAO와 Repository 계층 분리
- Service가 Repository 인터페이스에 의존하도록 변경
- Spring Annotation 기반 Bean 등록 및 의존성 주입
- 기존 Servlet Controller를 Spring MVC Controller로 전환
- JSP 화면 간소화 및 외부 정적 리소스 의존성 제거

---

## 2. 기존 구조와 변경 구조

### 기존 구조

```text
Controller (Servlet)
    ↓
Service
    ↓
DAO
    ↓
Database / DBUtil
    ↓
JDBC
    ↓
MySQL
```

기존에는 DAO가 SQL 실행, Connection 관리, ResultSet 매핑 및 트랜잭션 처리를 담당했습니다.

또한 Controller와 Service에서 객체를 직접 생성하여 연결하는 방식이었습니다.

### 변경 구조

```text
Controller
    ↓
Service
    ↓
Repository (Interface)
    ↓
RepositoryImpl
    ↓
DAO (MyBatis Mapper)
    ↓
Mapper XML
    ↓
MySQL
```

Spring Container를 통해 각 객체를 관리하고 생성자 주입 방식으로 의존성을 연결하도록 변경했습니다.

---

## 3. 계층별 역할 및 변경 사항

### 3.1 Controller

기존 `HttpServlet` 기반 Controller를 Spring MVC 구조로 변경했습니다.

| 기존 방식 | 변경 방식 |
|---|---|
| `extends HttpServlet` | 제거 |
| `@WebServlet` | `@RestController`, `@Controller` |
| `doGet()`, `doPost()` | `@GetMapping`, `@PostMapping` |
| `req.getParameter()` | `@RequestParam` |
| 직접 JSON 직렬화 | Spring HTTP 메시지 변환기 |
| 직접 객체 생성 | 생성자 주입 |

Controller별 변경 사항:

- `HomeController`: `@Controller` 적용 및 JSP View 반환
- `MemberController`: `@RestController` 적용 및 MemberService 주입
- `TourController`: `@RestController` 적용 및 관광공사 API 응답 처리

### 3.2 Service

Service는 비즈니스 로직을 담당합니다.

기존에는 `MemberDao`를 직접 의존했지만, 변경 후에는 `MemberRepository` 인터페이스에 의존하도록 수정했습니다.

```java
@Service
public class MemberService {

    private final MemberRepository repository;

    public MemberService(MemberRepository repository) {
        this.repository = repository;
    }
}
```

주요 책임:

- 회원가입 및 입력값 검증
- 로그인 및 비밀번호 검증
- 회원 정보 조회 및 수정
- 회원 탈퇴
- 비밀번호 재설정 요청 및 처리

DB 접근 기술이나 Mapper 구현 방식에 직접 의존하지 않도록 변경했습니다.

### 3.3 Repository

Service와 데이터 접근 계층 사이의 추상화 계층입니다.

Repository 인터페이스는 Service에서 사용할 데이터 접근 기능을 정의합니다.

```java
public interface MemberRepository {

    MemberAccount findByEmail(String email);

    MemberAccount findById(long id);

    void create(String email, String name, String hash);

    void update(long id, String name, String region);

    void delete(long id);

    void issueReset(
        long id,
        String tokenHash,
        Instant now,
        Instant expiresAt
    );

    boolean resetPassword(
        String tokenHash,
        String passwordHash,
        Instant now
    );
}
```

`MemberRepositoryImpl`은 해당 인터페이스를 구현하며 실제 데이터 접근 작업을 수행합니다.

주요 책임:

- MyBatis Mapper 호출
- 여러 SQL을 하나의 작업으로 조합
- 트랜잭션 관리
- DB 예외 변환

Spring 연동 이후에는 `SqlSessionFactory`를 직접 사용하지 않고 Mapper를 생성자 주입받도록 변경했습니다.

```java
@Repository
public class MemberRepositoryImpl implements MemberRepository {

    private final MemberDao dao;

    public MemberRepositoryImpl(MemberDao dao) {
        this.dao = dao;
    }
}
```

### 3.4 DAO (MyBatis Mapper)

기존 JDBC DAO를 MyBatis Mapper Interface 방식으로 변경했습니다.

기존에는 Java 코드 내부에서 SQL 작성, PreparedStatement 실행, ResultSet 매핑을 수행했습니다.

변경 후에는 다음과 같이 역할을 분리했습니다.

- `MemberDao.java`: SQL 실행 메서드 선언
- `MemberMapper.xml`: 실제 SQL 작성 및 결과 매핑

Mapper Interface와 XML의 namespace 및 SQL id를 연결하여 사용합니다.

MyBatis Mapper는 `@MapperScan`을 통해 Spring Bean으로 등록합니다.

### 3.5 DTO

기존 `Member` Record는 유지하고 인증에 필요한 회원 정보를 별도 DTO로 분리했습니다.

```text
model
├── Member.java
└── MemberAccount.java
```

`Member`는 일반 회원 정보를 표현하고, `MemberAccount`는 비밀번호 해시와 인증 버전 등의 인증 관련 정보를 함께 전달합니다.

---

## 4. Spring Annotation 적용

각 계층의 역할에 맞춰 Spring Annotation을 적용했습니다.

| Annotation | 적용 클래스 | 역할 |
|---|---|---|
| `@SpringBootApplication` | Main Application | Spring Boot 애플리케이션 실행 및 자동 설정 |
| `@MapperScan` | Main Application | MyBatis Mapper 패키지 스캔 |
| `@RestController` | API Controller | REST API 처리 |
| `@Controller` | HomeController | JSP View 반환 |
| `@RequestMapping` | Controller | 공통 URL 매핑 |
| `@GetMapping` | Controller | GET 요청 매핑 |
| `@PostMapping` | Controller | POST 요청 매핑 |
| `@Service` | Service | 비즈니스 로직 Bean 등록 |
| `@Repository` | Repository 구현체 | 데이터 접근 계층 Bean 등록 |
| `@Component` | ResetOutbox | 일반 Spring Bean 등록 |
| `@Transactional` | 트랜잭션 처리 메서드 | 트랜잭션 관리 |
| `@Value` | TourController | 환경 설정값 주입 |

### Main Application 설정

```java
@SpringBootApplication
@MapperScan("com.enjoytrip.web.dao")
public class EnjoyTripApplication {

    public static void main(String[] args) {
        SpringApplication.run(EnjoyTripApplication.class, args);
    }
}
```

`@MapperScan`을 통해 DAO 패키지의 Mapper Interface를 Spring Bean으로 등록합니다.

일반적인 의존성 연결은 생성자 주입 방식을 사용합니다.

---

## 5. 트랜잭션 관리 변경

기존 JDBC에서는 Connection의 `setAutoCommit(false)`, `commit()`, `rollback()`을 직접 호출했습니다.

MyBatis 및 Spring 연동 후에는 Spring의 트랜잭션 관리 기능을 사용하도록 변경했습니다.

특히 비밀번호 재설정 기능은 여러 SQL 작업을 하나의 트랜잭션으로 처리합니다.

### 비밀번호 재설정 요청

```text
issueReset()
    │
    ├── 기존 재설정 토큰 삭제
    ├── 신규 토큰 INSERT
    │
    └── COMMIT
```

### 비밀번호 재설정

```text
resetPassword()
    │
    ├── 유효한 토큰 조회 (SELECT FOR UPDATE)
    ├── 회원 비밀번호 변경
    ├── auth_version 증가
    ├── 사용한 토큰 삭제
    │
    └── COMMIT
```

`@Transactional`을 적용하여 트랜잭션을 관리합니다.

MyBatis-Spring이 현재 트랜잭션에 연결된 SqlSession과 Connection을 관리하므로 직접 세션을 생성하거나 종료할 필요가 없습니다.

---

## 6. Controller 변경

기존 Servlet 방식에서 Spring MVC 방식으로 전환했습니다.

### HomeController

기존 `RequestDispatcher.forward()` 대신 View 이름을 반환합니다.

```java
@Controller
public class HomeController {

    @GetMapping({"/", "/home"})
    public String home() {
        return "home";
    }
}
```

### MemberController

회원 API를 Spring MVC 방식으로 변경했습니다.

주요 API:

| Method | URL | 기능 |
|---|---|---|
| GET | `/api/members/session` | 세션 및 CSRF 토큰 조회 |
| GET | `/api/members/me` | 현재 회원 조회 |
| POST | `/api/members/signup` | 회원가입 |
| POST | `/api/members/login` | 로그인 |
| POST | `/api/members/logout` | 로그아웃 |
| POST | `/api/members/update` | 회원 정보 수정 |
| POST | `/api/members/delete` | 회원 탈퇴 |
| POST | `/api/members/password-request` | 비밀번호 재설정 요청 |
| POST | `/api/members/password-reset` | 비밀번호 재설정 |

기존 세션 기반 인증과 CSRF 검증 로직은 유지했습니다.

### TourController

한국관광공사 TourAPI를 호출하는 기존 Servlet을 Spring REST Controller로 변경했습니다.

주요 API:

| Method | URL | 기능 |
|---|---|---|
| GET | `/api/tour/ldongCode2` | 법정동 코드 조회 |
| GET | `/api/tour/areaBasedList2` | 지역 기반 관광정보 조회 |
| GET | `/api/tour/detailCommon2` | 관광지 공통정보 조회 |
| GET | `/api/tour/detailIntro2` | 관광지 소개정보 조회 |

`@PathVariable`, `@RequestParam`으로 요청값을 전달받고 `ResponseEntity`로 응답하도록 변경했습니다.

TourAPI 인증키는 `TOUR_API_KEY` 환경변수에서 주입받습니다.

---

## 7. 화면 구조 변경

기존 EnjoyTrip 화면은 여러 CSS 및 JavaScript 파일과 Bootstrap, Lucide 등의 외부 라이브러리를 사용했습니다.

이번 마이그레이션에서는 화면 구조를 단순화하고 `home.jsp` 하나에 CSS와 JavaScript를 포함하도록 변경했습니다.

주요 변경 사항:

- 기존 Bootstrap 및 Lucide 의존성 제거
- 외부 CSS 파일 의존성 제거
- 외부 JavaScript 파일 의존성 제거
- 회원가입 및 로그인 화면 단순화
- 지역 및 테마별 관광지 검색 UI 유지
- 검색 결과 카드 출력
- Spring Controller API 연동

기존 지도 표시, 경로 최적화 등 일부 기능은 간소화 과정에서 화면에서 제외했습니다.

---

## 8. 최종 패키지 구조

```text
src/main
├── java
│   └── com/enjoytrip/web
│       ├── EnjoyTripApplication.java
│       │
│       ├── controller
│       │   ├── HomeController.java
│       │   ├── MemberController.java
│       │   └── TourController.java
│       │
│       ├── dao
│       │   └── MemberDao.java
│       │
│       ├── model
│       │   ├── Member.java
│       │   └── MemberAccount.java
│       │
│       ├── repository
│       │   ├── MemberRepository.java
│       │   └── MemberRepositoryImpl.java
│       │
│       ├── service
│       │   ├── MemberService.java
│       │   ├── ResetOutbox.java
│       │   └── ...
│       │
│       └── util
│           └── ...
│
├── resources
│   ├── application.properties
│   └── mappers
│       └── MemberMapper.xml
│
└── webapp
    └── WEB-INF
        └── views
            └── home.jsp
```

---

## 9. 향후 정리 및 확인 사항

- [ ] 기존 JDBC DAO 및 SQL 실행 코드 제거
- [ ] `Database`, `DBUtil` 사용처 확인 후 제거
- [ ] 기존 JDBC 기반 테스트 코드 정리 또는 Spring 통합 테스트로 전환
- [ ] 회원가입 및 로그인 기능 검증
- [ ] Mapper XML과 DTO 매핑 검증
- [ ] 비밀번호 재설정 트랜잭션 및 롤백 검증
- [ ] 세션 및 CSRF 검증
- [ ] TourAPI 연동 및 API Key 설정 확인
- [ ] JSP View Resolver 및 실행 환경 확인

---

## 10. 기대 효과

이번 리팩토링을 통해 다음과 같은 구조적 개선을 진행했습니다.

1. **계층별 책임 분리**: Controller, Service, Repository, Mapper의 역할을 구분했습니다.
2. **의존성 역전**: Service가 구체적인 MyBatis 구현체가 아닌 Repository 인터페이스에 의존하도록 변경했습니다.
3. **SQL 관리 개선**: Java 코드와 SQL을 분리하여 Mapper XML에서 관리하도록 변경했습니다.
4. **객체 관리 자동화**: 직접 객체를 생성하던 방식에서 Spring Container 기반의 의존성 주입 방식으로 전환했습니다.
5. **트랜잭션 관리 개선**: 직접 Connection을 제어하던 방식에서 Spring의 선언적 트랜잭션 관리 방식으로 전환했습니다.
6. **유지보수성 개선**: 추후 데이터 접근 기술이나 비즈니스 로직이 변경되더라도 계층별 변경 범위를 최소화할 수 있도록 구조를 개선했습니다.

