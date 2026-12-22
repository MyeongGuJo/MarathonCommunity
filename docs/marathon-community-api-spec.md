# 마라토너 DB 및 REST API 명세

이 문서는 [인수 조건](marathon-community-acceptance-criteria.md)과 [와이어프레임](marathon-community-wireframe.html)에 따른 데이터 모델, API 계약, 오류 응답을 정의한다. 기능별 우선순위는 인수 조건을 따른다.

## MySQL DDL

[MySQL DDL](marathon-community-ddl.sql)은 MySQL 8.0.16+를 대상으로 한다. 빈 데이터베이스에 회원·게시글·대회 등 전체 테이블을 외래 키 참조 순서에 맞춰 생성한다.

| 관계 | 저장 규칙 |
| --- | --- |
| 대회 회차·리뷰 | `marathons.id` 한 건을 한 회차로 취급한다. 리뷰는 `board_posts.marathon_id`가 설정된 게시글이다. `marathon_course_id`는 선택이며 서버에서 게시글과 같은 회차의 종목인지 검증한다. 일반 게시글은 대회 연결 없이 등록할 수 있다. 대회 ID를 지정하면 외래 키와 서버 검증으로 회차의 존재를 보장한다. 종목에는 소속 대회가 필수이며, 게시글에 종목을 지정하면 서버가 게시글의 대회와 일치하는지 확인한다. 대회 삭제 시 게시글은 보존하고 대회·종목 연결은 해제한다. |
| 코스 경로 | 검증된 [코스 데이터](marathon-course-data.md)를 `course_id` 기준으로 연결한다. 대회 상세의 `courses[].courseType`으로 `FULL`은 42.195km, `HALF`는 21.0975km, `10K`는 10km, `5K`는 5km를 표시한다. `ETC`는 확인된 경로의 `distanceMeters`가 있을 때만 숫자 거리를 표시한다. 경로·거리 실측값·좌표·고도는 자료가 있는 항목만 제공한다. `route_geojson`은 표준 GeoJSON Geometry, `route_points`는 DB JSON에 `start_point`, `finish_point`, `turnaround_points`로 두고 API에서 camelCase로 변환한다. 좌표 배열 순서는 경도, 위도다. |
| 리뷰 조회 | 요청한 대회 회차 ID에 연결된 게시글만 조회한다. AC-17에서는 같은 시리즈로 확인된 이전 회차의 공개 후기를 별도로 모아 조회한다. 시리즈 식별자, 회차 매핑 기준 및 통합 조회 계약은 AC-17 구현 전에 확정한다. |
| 참가 인증 | 회원·회차당 한 건. 파일은 비공개 저장소에 두고 DB에는 객체 키만 저장한다. `participationVerified`는 게시글의 작성자 ID와 `marathonId`가 모두 일치하는 `VERIFIED` 인증이 있을 때만 `true`다. 지난 회차 통합 조회에서도 조회 화면이 가리키는 대회와 관계없이 각 리뷰에 연결된 원래 회차를 사용한다. 증빙 검토 주체와 허용 형식·한도는 구현 전 확정한다. |
| 댓글 | 대댓글은 같은 글의 최상위 댓글에만 달 수 있다. FK는 같은 글 소속을 보장하고 서버는 깊이 1 제한을 확인한다. 삭제 시 본문을 지우고 삭제 시각을 기록해 남아 있는 대댓글의 문맥을 보존한다. |
| 정기 수집 | `external_id`로 같은 회차를 갱신한다. 종목 매칭 키가 확정되기 전에는 기존 `course_id`를 보존하고 모호한 종목의 변경은 보류한다. 회차별 성공 시각은 데이터와 같은 트랜잭션에서 갱신한다. 수집 실패 시 기존 정보와 시각을 유지한다. |
| AI 대화 | 회원 소유권 기준으로 조회한다. 임시 대화 가져오기는 회원·`client_import_id`당 한 번이며, 메시지와 메타데이터를 같은 트랜잭션에서 생성한다. 동일 ID·동일 본문 재시도는 기존 결과를 사용한다. 삭제 시 메시지를 지우고, 삭제된 가져오기 요청의 재시도로 대화가 재생성되지 않도록 ID와 해시를 보관 기간 동안 유지한다. |

초기 스키마 적용 후 [대회 샘플 데이터](../src/main/resources/marathonSampleData.sql)를 같은 DB에 한 번 적재한다. 초기 조회와 추천은 적재된 데이터를 사용하고, 정기 수집은 이후 갱신을 담당한다.

## 공통 계약

- DB의 식별자·컬럼은 snake_case, JSON 키는 camelCase다. 상태 문자열은 표에 제시된 값을 사용한다. `GET`·`DELETE` 요청 본문은 없다.
- 세션 쿠키로 회원을 식별한다. 먼저 `GET /api/members/session`으로 쿠키와 `csrf`를 받고, 회원 정보나 콘텐츠를 변경하는 요청에는 쿠키와 `X-CSRF-Token` 헤더를 함께 보낸다. 로그인·가입 후에는 새 세션의 토큰을 다시 조회한다.
- 날짜는 `YYYY-MM-DD`, 대회 현지 시각은 `HH:mm:ss`로 표현한다. 신규 타임스탬프는 ISO 8601 UTC로 응답하고 화면은 한국 시간으로 변환한다. 접수 상태는 한국 날짜 기준으로 계산한다. 시작·마감일이 모두 있을 때 마감일까지 접수 중으로 보고, 일정이 불명확하면 `UNKNOWN`이다. 조기 마감은 확인된 데이터가 있을 때 반영한다.
- 공개 API는 대회 상세·코스·리뷰·댓글 열람, AI 추천이다. 게시글·댓글 수정·삭제는 작성자 본인과 관리자에게 허용한다. 권한은 서버 세션의 회원과 DB 역할로 판단한다. 즐겨찾기·인증 상태·AI 대화는 로그인한 본인 계정 범위다.

## 회원과 로그인 복귀 · AC-01~03, AC-14

| 메서드·경로 | 요청 | 성공 응답 |
| --- | --- | --- |
| GET `/api/members/session` | 없음 | 200 `{ "member": null, "csrf": "sessionToken" }`. 로그인 상태면 member에 회원 객체 |
| POST `/api/members/signup` | 폼 `name`, `email`, `password` | 200 회원 객체, 가입 즉시 세션 생성 |
| POST `/api/members/login` | 폼 `email`, `password` | 200 회원 객체, 세션 교체 |
| POST `/api/members/logout` | 토큰·쿠키 | 200 `{ "message": "로그아웃되었습니다." }` |
| GET `/api/members/me` | 회원 쿠키 | 200 회원 객체 |
| POST `/api/members/update` | 폼 `name`, `region` | 200 수정된 회원 객체 |

회원 폼은 `application/x-www-form-urlencoded`로 전송한다. 아래 첫 세 객체는 폼에 전송할 필드를 JSON으로 표기한 예시다. 로그인 또는 가입이 끝나면 `/account?redirect=...`에 지정된 서비스 내부 화면으로 돌아간다. 복귀 대상이 없거나 접근할 수 없으면 `/community`로 이동한다.

```json
[
  {"name":"김러너","email":"runner@example.com","password":"examplePassword"},
  {"email":"runner@example.com","password":"examplePassword"},
  {"name":"김러너","region":"서울"},
  {"id":42,"email":"runner@example.com","name":"김러너","region":"서울"}
]
```

## 대회·코스·캘린더 · AC-04~05, AC-10~11, AC-13

| 메서드·경로 | 요청 | 성공 응답 |
| --- | --- | --- |
| GET `/api/marathons/options` | 없음 | 200 대회 요약 배열 |
| GET `/api/marathons/{id}` | 대회 ID | 200 대회 상세, 접수 상태, 마지막 수집 시각 |
| GET `/api/marathons/{id}/courses/{courseId}/route` | 대회와 종목 ID | 200 코스 경로. 종목이 존재하고 경로 행이 없거나 경로가 미등록이면 200과 `courseDataStatus: "UNAVAILABLE"`, `geometry: null`을 반환한다. 경로 행도 없으면 `distanceMeters`는 null이다. |

대회 요약 예시: `{"marathonId":1,"name":"서울 봄 마라톤","eventDate":"2027-03-14","location":"서울 올림픽공원","detailUrl":"/marathons/1"}`.

```json
{
  "marathonId":1,"externalId":"spring-2027","slug":"spring-2027","name":"서울 봄 마라톤",
  "description":null,"type":"ROAD","scale":null,"officialSite":"https://example.com/race",
  "startDate":"2027-03-14","endDate":"2027-03-14","startTime":"09:00:00","endTime":null,
  "regStartDate":"2027-01-10","regEndDate":"2027-02-28","region":"서울","venue":"올림픽공원",
  "address":null,"latitude":37.52,"longitude":127.12,
  "extraInfo":{"park":null,"souvenir":"기념 티셔츠","program":null,"memo":null,"hosts":null},
  "courses":[{"courseId":7,"rawName":"5K","courseType":"5K","price":30000}],
  "registrationStatus":"OPEN","lastSyncedAt":"2027-01-11T21:00:00Z"
}
```

```json
{
  "courseId":7,"courseDataStatus":"VERIFIED","distanceMeters":5000,
  "elevationGainMeters":25,"cutoffMinutes":60,
  "geometry":{"type":"LineString","coordinates":[[127.12,37.52],[127.13,37.53]]},
  "startPoint":[127.12,37.52],"finishPoint":[127.13,37.53],"turnaroundPoints":[],
  "sourceUrl":"https://example.com/course","sourceNote":"공식 안내 참고"
}
```

캘린더 버튼은 상세 응답의 날짜로 링크를 생성한다. 개최일·시각이 있으면 한국 시간 일정, 날짜만 있으면 종일 일정이다. 접수 기간 종일 일정은 마지막 날까지 포함하도록 Google 캘린더에 전달하는 종료 날짜를 마감일 다음 날로 계산한다. 필요한 날짜가 없으면 버튼을 비활성화한다. 수집은 내부 스케줄러가 실행하고, 캘린더는 사용자가 Google에서 저장한다. 둘 다 별도 공개 쓰기 API가 필요 없다.

## 게시글·리뷰·댓글 · AC-06~07, AC-15

| 메서드·경로 | 요청 | 성공 응답 |
| --- | --- | --- |
| GET `/api/community/posts` | `region`, `keyword`, `page` 선택 | 200 게시글 페이지 |
| GET `/api/community/posts/{postId}` | `increaseView` 선택, 기본 true | 200 게시글 객체 |
| GET `/api/marathons/{id}/reviews` | `page` 선택, 기본 1 | 200 게시글 페이지. 요청한 회차 ID에 연결된 글만 반환 |
| POST `/api/community/posts` | 게시글 JSON | 201 `{"postId":42,"message":"게시글을 등록했습니다."}` |
| PUT `/api/community/posts/{postId}` | 게시글 JSON | 200 `{"message":"게시글을 수정했습니다."}` |
| DELETE `/api/community/posts/{postId}` | 없음 | 204 |
| GET `/api/community/posts/{postId}/comments` | `parentCommentId`, `page` 선택 | 200 댓글 페이지. 부모 생략 시 최상위 댓글 |
| POST `/api/community/posts/{postId}/comments` | `content`, 선택 `parentCommentId` | 201 댓글 객체 |
| PATCH `/api/community/posts/{postId}/comments/{commentId}` | `content` | 200 댓글 객체 |
| DELETE `/api/community/posts/{postId}/comments/{commentId}` | 없음 | 204 |

게시글 JSON은 `{"region":"서울","title":"첫 5K 후기","content":"급수대와 코스가 좋았어요.","marathonId":1,"marathonCourseId":7}`이다. `marathonCourseId`는 생략 또는 null을 허용한다. 일반 글은 `marathonId`도 생략하거나 null로 보낼 수 있다. 대회 화면에서 리뷰를 작성할 때는 진입한 대회 회차 ID를 자동 연결하고 별도 참가 회차를 입력받지 않는다. 종목을 지정하면 서버가 해당 회차 소속인지 검증한다. 리뷰 작성에는 참가 인증을 요구하지 않는다. 제목 2~100자, 본문 5~10,000자, 검색어 최대 50자, 목록은 1부터 시작하고 10건씩 조회한다. 댓글과 대댓글은 작성·수정 시 앞뒤 공백을 제외하고 1~500자로 제한한다. 수정은 내용만 바꾸며 대댓글의 부모는 유지한다.

```json
{
  "posts":[{
    "postId":42,"memberId":42,"authorName":"김러너","region":"서울","title":"첫 5K 후기",
    "content":"급수대와 코스가 좋았어요.","viewCount":10,"marathonId":1,
    "marathonSummary":{"marathonId":1,"name":"서울 봄 마라톤","eventDate":"2027-03-14","location":"서울 올림픽공원","detailUrl":"/marathons/1"},
    "createdAt":"2027-03-15T02:00:00Z","updatedAt":"2027-03-15T02:00:00Z",
    "marathonCourseId":7,"participationVerified":true
  }],
  "page":1,"pageSize":10,"totalCount":1,"totalPages":1,"region":"","keyword":""
}
```

댓글 요청 예시는 `{"parentCommentId":102,"content":"급수대가 중간에 있었어요."}`이며 수정은 `{"content":"급수대가 반환점 앞에 있었어요."}`다.

```json
{
  "comments":[{"commentId":103,"postId":42,"parentCommentId":102,"authorName":"김러너",
    "content":"급수대가 중간에 있었어요.","deleted":false,"replyCount":0,
    "createdAt":"2027-03-15T02:00:00Z","updatedAt":"2027-03-15T02:00:00Z"}],
  "page":1,"pageSize":10,"totalCount":1,"totalPages":1
}
```

삭제된 댓글 응답은 `deleted: true`, `content: null`, `authorName: null`로 반환한다. 부모 삭제 뒤 남은 대댓글은 읽을 수 있다.

## 참가 인증과 즐겨찾기 · AC-12, AC-18

| 메서드·경로 | 요청 | 성공 응답 |
| --- | --- | --- |
| POST `/api/members/me/participation-verifications` | multipart 폼 `marathonId`, 파일 `proof` | 201 인증 객체 |
| GET `/api/members/me/participation-verifications` | 선택 `page`, `marathonId` | 200 `{"verifications":[],"page":1,"pageSize":10,"totalCount":0,"totalPages":0}` |
| GET `/api/members/me/favorites` | 선택 `page` | 200 즐겨찾기 페이지 |
| GET `/api/members/me/favorites/{marathonId}` | 대회 ID | 200 `{"marathonId":1,"favorited":false}` |
| PUT `/api/members/me/favorites/{marathonId}` | 대회 ID, 본문 없음 | 204 |
| DELETE `/api/members/me/favorites/{marathonId}` | 대회 ID | 204 |

증빙 제출은 `multipart/form-data`의 실제 파일을 전송한다. 필드 표기는 `{"marathonId":1,"proof":"<binary part>"}`. 인증 응답 예시는 `{"verificationId":21,"marathonId":1,"status":"PENDING","submittedAt":"2027-03-15T02:00:00Z","decidedAt":null}`이다. 중복 제출은 409로 처리하며 반려 후 재제출 정책과 관리자 검토 API는 증빙 정책 확정 후 설계한다. 즐겨찾기 저장·해제는 반복 요청에도 같은 상태를 유지한다.

```json
{"favorites":[{"marathonId":1,"name":"서울 봄 마라톤","eventDate":"2027-03-14",
  "location":"서울 올림픽공원","detailUrl":"/marathons/1","favoritedAt":"2027-03-15T02:00:00Z"}],
  "page":1,"pageSize":10,"totalCount":1,"totalPages":1}
```

## AI 추천 및 대화 · AC-08~09, AC-16

| 메서드·경로 | 요청 | 성공 응답 |
| --- | --- | --- |
| POST `/ai/marathons/chat` | 아래 추천 요청 | 200 추천 결과. 비회원 허용 |
| POST `/api/members/me/ai-conversations/import` | 아래 가져오기 JSON | 최초 201, 같은 내용 재시도 200. `{"conversationId":51}` |
| GET `/api/members/me/ai-conversations` | 선택 `page` | 200 목록과 페이지 정보 |
| GET `/api/members/me/ai-conversations/{conversationId}` | 선택 `beforeMessageId` | 200 대화 및 최근 메시지. 커서로 이전 메시지 조회 |
| DELETE `/api/members/me/ai-conversations/{conversationId}` | 없음 | 204 |

추천 요청 예시는 `{"message":"3월 서울의 첫 5km 대회를 추천해 줘","conversationId":null,"history":[]}`다. `message`는 1~500자로 받는다. 날짜 조건은 이 자연어 메시지에서 해석한다. 날짜가 불명확하면 다시 묻고, 존재하지 않는 날짜나 역전된 기간은 400 `AI_INVALID_DATE_RANGE`로 반환한다. 날짜 오류가 있으면 추천 목록은 표시하지 않고 기존 대화는 유지한다. 비회원은 최근 브라우저 대화를 `history`로 전달할 수 있다. 회원 대화는 서버의 본인 대화 기록을 사용하며 `conversationId`가 없으면 첫 성공 응답에서 새 ID를 발급한다. AC-16 적용 전에는 `conversationId: null`로 결과를 반환한다. 비회원의 공개 추천 호출에는 회원 세션이 필요 없고, 회원 대화에 저장되는 호출은 CSRF 검증을 적용한다.

```json
{
  "conversationId":51,"resultType":"MATCHED","answer":"코스 자료가 확인된 5km 대회입니다.",
  "recommendations":[{
    "marathonId":1,"name":"서울 봄 마라톤","eventDate":"2027-03-14","region":"서울",
    "courseId":7,"courseName":"5K","reason":"코스의 획득 고도가 낮습니다.",
    "courseLevelStatus":"CONFIRMED",
    "evidence":[{"type":"COURSE_DATA","eventYear":2027,"courseId":7,"postId":null}],
    "detailUrl":"/marathons/1"
  }],"alternatives":[]
}
```

일치 없음은 200 `{"conversationId":null,"resultType":"NO_MATCH","answer":"날짜 범위를 넓혀 보세요.","recommendations":[],"alternatives":[]}`다. 대안을 담을 때는 추천 항목과 같은 형식에 `changedConditions` 배열을 추가한다. 수준 근거가 부족한 대안은 `courseLevelStatus: "UNKNOWN"`으로 표시한다. 추천 대상과 같은 회차의 후기 근거는 `type: "REVIEW"`, 실제 후기 회차 연도·종목과 `postId`를 포함한다.

```json
{"clientImportId":"b7362cd3-25d2-4ca1-9b93-cddef637f460",
 "messages":[{"role":"USER","content":"서울 5km 대회 알려줘"},
             {"role":"ASSISTANT","content":"3월 대회를 확인했어요."}]}
```

가져온 AI 응답은 대화 표시용 데이터로만 다룬다. 응답 본문은 추천 모델을 재호출하지 않고 저장된 메시지에서 구성한다. 목록 예시는 `{"conversations":[{"conversationId":51,"updatedAt":"2027-03-15T02:00:00Z"}],"page":1,"pageSize":10,"totalCount":1,"totalPages":1}`이다. 상세 예시는 `{"conversationId":51,"messages":[{"messageId":301,"role":"USER","content":"서울 5km 대회 알려줘","createdAt":"2027-03-15T02:00:00Z"}],"nextBeforeMessageId":null}`이다. 상세 메시지는 ID 오름차순으로 표시하고 다음 커서는 이전 메시지가 있을 때 반환한다.

## 에러 코드

오류 응답에는 HTTP 상태와 함께 `code`, `message`, `fieldErrors`를 제공한다. 필드 검증 외 오류의 `fieldErrors`는 빈 배열이다.

```json
{
  "code":"VALIDATION_ERROR",
  "message":"입력값을 확인해 주세요.",
  "fieldErrors":[{"field":"title","reason":"제목은 2~100자로 입력해 주세요."}]
}
```

| HTTP | code | 발생 조건 및 화면 처리 |
| --- | --- | --- |
| 400 | `VALIDATION_ERROR` | 필수값·길이·형식·지역·회차와 종목 조합 오류. 필드 표시, 입력 내용 유지 |
| 400 | `AI_INVALID_DATE_RANGE` | 존재하지 않는 날짜 또는 시작일이 종료일보다 늦음. 정정할 조건을 안내하고 대화 유지 |
| 400 | `INVALID_COMMENT_PARENT` | 삭제된 부모 또는 대댓글 아래로 추가 답글 요청. 댓글 목록 새로 확인 |
| 401 | `AUTH_REQUIRED` | 회원 기능에 로그인 필요 또는 세션 만료. 로그인 안내 |
| 401 | `INVALID_CREDENTIALS` | 이메일·비밀번호 불일치. 공통 실패 메시지 |
| 403 | `CSRF_INVALID` | 세션과 토큰 불일치. 세션 조회 후 새 토큰 확보 |
| 403 | `ACCESS_DENIED` | 본인 또는 관리자만 가능한 게시글·댓글 변경 |
| 404 | `MARATHON_NOT_FOUND` | 대회 미존재 |
| 404 | `COURSE_NOT_FOUND` | 종목 미존재 또는 URL 회차와 다른 종목 |
| 404 | `POST_NOT_FOUND` / `COMMENT_NOT_FOUND` | 게시글·댓글 미존재 또는 URL의 글과 다른 댓글 |
| 404 | `CONVERSATION_NOT_FOUND` | 대화가 없거나 삭제됨 또는 다른 회원의 대화 |
| 409 | `EMAIL_ALREADY_EXISTS` | 등록된 이메일. 가입 화면에서 확인 안내 |
| 409 | `VERIFICATION_ALREADY_EXISTS` | 같은 회차에 이미 인증 제출 건 존재 |
| 409 | `AI_IMPORT_CONFLICT` | 같은 가져오기 ID에 다른 본문이 제출됐거나 이미 삭제한 대화를 다시 가져오려 함 |
| 413 | `PROOF_TOO_LARGE` | 확정된 증빙 제한 초과 |
| 415 | `UNSUPPORTED_PROOF_TYPE` | 지원하지 않는 증빙 파일 형식 |
| 429 | `AI_RATE_LIMITED` | AI 요청 허용량 초과. 재시도 가능 시각 안내 |
| 503 | `AI_UNAVAILABLE` | 모델 서비스 또는 필수 의존성 일시 장애 |
| 504 | `AI_TIMEOUT` | AI 응답 시간 초과. 입력과 기존 대화 유지, 재전송 활성화. 지연 응답은 화면에 추가하지 않음 |
| 500 | `INTERNAL_ERROR` | 예상치 못한 오류. 화면에는 공통 메시지 표시 |

AC-09의 검색 결과 없음과 AC-05의 경로 미등록은 정상 응답이다. 정기 수집 장애는 내부에서 기록하며 공개 상세 화면은 마지막 성공 상태를 계속 사용한다.
