# 마라톤 코스 데이터

- `course-data/`의 GeoJSON은 비교용 지도에 표시하는 경로다. 함께 있는 GPX는 원본 보존이나 GPS 도구에서 확인할 때 쓴다.
- `course-data/gpxkorea/`에는 DB 종목과 연결된 GPX코리아 자료를 저장한다. 각 파일의 출처, 저작자 표시, ODbL 정보를 유지한다. 주최 측 안내도를 참고해 재구성한 경로는 파일 속성에서 공식 트랙 여부를 확인한다.
- `course-data/incoming/gemini/`는 검증 후보 폴더다. 최초 작업본과 Codex가 수정한 후보를 이 폴더에서 읽는다.
- `gemini-course-worklist.json`에는 검증 후보를 대조할 DB 종목이 들어 있다. `courseId`, `marathonId`, `externalId`, `eventDate`를 함께 확인한다. `codex-course-review-batches.json`에는 Codex가 검토한 154종목의 작업 목록이 있다. 그중 146종목에 경로가 있고 8종목은 데이터 없음으로 처리했다.

공식 안내도와 공개 지도를 바탕으로 그린 후보에는 출처와 추정이 들어간 구간을 기록한다. 코스나 반환점을 공개 자료에서 특정하기 어려우면 `geometry`를 `null`로 두고 `courseDataStatus`를 `unavailable`로 지정한다. 서비스 지도에 반영할 때는 검증을 통과한 대회·연도·종목의 파일을 선택한다.

검증 화면 사용법은 [마라톤 코스 검증](marathon-course-review.md)을 참고한다.
