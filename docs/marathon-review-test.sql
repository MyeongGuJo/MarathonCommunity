-- 개발용 가상 후기. 실제 참가자나 회원과 관련 없는 창작 데이터입니다.
-- marathon-data-test.sql 적용 후 실행. 17개 시도별 5개 대회(울산 4개), 총 84개 대회 500건.
-- 후기 2·5·7개인 대회는 각각 10개, 3·4·6·8·9·10개인 대회는 각각 9개입니다.
-- 강릉·용인·무주는 선정 시 강원·경기·전북에 포함하며 게시물에는 원본 지역을 사용합니다.
-- 기존 글은 보존하고 같은 대회에 동일한 비회원 작성자와 제목이 있는 경우 건너뜁니다.
SET NAMES utf8mb4;
START TRANSACTION;
INSERT INTO board_posts (member_id, marathon_id, author_name, region, title, content, view_count, created_at, updated_at)
SELECT NULL, m.id, r.nickname, m.region, r.title, r.content, r.views,
       TIMESTAMPADD(MINUTE, r.delay_minutes, DATE_ADD(m.end_date, INTERVAL 1 DAY)),
       TIMESTAMPADD(MINUTE, r.delay_minutes, DATE_ADD(m.end_date, INTERVAL 1 DAY))
FROM (
    -- 대회 251 · 후기 5개
    SELECT 251 AS race, '호반한바퀴' AS nickname, '송암에서 만난 아버지' AS title, '아버지는 5키로, 저는 하프 뛰었습니다. 들어오면서 저보다 먼저 완주한 아버지가 폰 들고 뛰어오시는 걸 보고 빵 터졌네요.' AS content, 612 AS delay_minutes, 44 AS views
    UNION ALL SELECT 251 AS race, '주말의정석' AS nickname, '춘천 가는 첫차' AS title, '기차에서 좀 자려 했는데 옆자리도 러너라 신발 얘기 하다 보니 도착. 10km 내내 졸리더니 집에 오는 길은 기억도 없어요.' AS content, 7949 AS delay_minutes, 85 AS views
    UNION ALL SELECT 251 AS race, '후평동자몽' AS nickname, '자원봉사자분 감사합니다' AS title, '출발 전에 헤매는데 직접 걸어와서 방향 알려 주셨어요. 송암은 몇 번 와 봤어도 대회 날엔 영 낯설더군요.' AS content, 3766 AS delay_minutes, 126 AS views
    UNION ALL SELECT 251 AS race, '춘천가는길' AS nickname, '혼자 뛰러 왔다가' AS title, '하프 17km쯤부터 서로 조금씩 앞서거니 하던 분이랑 끝나고 인사했습니다. 다음 춘천 대회 때 또 뵈면 좋겠네요.' AS content, 11103 AS delay_minutes, 3 AS views
    UNION ALL SELECT 251 AS race, '춘천일기' AS nickname, '송암 가는 택시 합승' AS title, '역 앞에서 운동화 보고 혹시나 하고 여쭤봤는데 같은 하프 참가자셨어요. 덕분에 택시비도 반으로 줄었네요.' AS content, 4779 AS delay_minutes, 5 AS views
    -- 대회 256 · 후기 2개
    UNION ALL SELECT 256 AS race, '동해댁' AS nickname, '삼척에서 첫 풀' AS title, '엑스포광장을 다시 보는데 울컥하더라고요. 서른다섯 넘어가면서 한 번씩 걷긴 했어도 제 발로 끝까지 왔습니다.' AS content, 2600 AS delay_minutes, 44 AS views
    UNION ALL SELECT 256 AS race, '고등어조림' AS nickname, '딱 30초 모자람' AS title, '10키로 50분 벽 진짜 높네요 ㅋㅋ 초반에 사람 사이로 너무 왔다 갔다 했나 봐요. 시계엔 10.2 찍힘.' AS content, 9937 AS delay_minutes, 85 AS views
    -- 대회 282 · 후기 9개
    UNION ALL SELECT 282 AS race, '라떼는두샷' AS nickname, '경포호 옆에서 몸풀기' AS title, '평소엔 강릉 오면 커피부터 마시는데 오늘은 일단 뛰고 마셨습니다. 빈속에 5km가 딱 좋았어요.' AS content, 7759 AS delay_minutes, 126 AS views
    UNION ALL SELECT 282 AS race, '초당순두부' AS nickname, '같은 모자가 너무 많아' AS title, '경포호수광장에서 검정 모자 쓴 친구 찾다가 출발도 전에 진 빠짐. 다음엔 사진 찍어서 위치 보내기로 했어요.' AS content, 3576 AS delay_minutes, 3 AS views
    UNION ALL SELECT 282 AS race, '콜드브루92' AS nickname, '경포 아침 냄새' AS title, '바다 냄새 날 줄 알았더니 광장에선 커피 향이 먼저 나더라구요.' AS content, 562 AS delay_minutes, 66 AS views
    UNION ALL SELECT 282 AS race, '밀가루요정' AS nickname, '빵빵런 이름 보고 왔다가' AS title, '빵 좋아하는 친구 따라갔다가 얼떨결에 생애 첫 10키로를 뛰었습니다. 종아리는 아직도 낯가리는 중.' AS content, 7865 AS delay_minutes, 127 AS views
    UNION ALL SELECT 282 AS race, '동서울막차' AS nickname, '강릉 당일치기 후기' AS title, '서울 올라오는 버스에서 둘 다 기절해서 휴게소도 못 들렀어요. 이럴 거면 하루 자고 올걸.' AS content, 3648 AS delay_minutes, 9 AS views
    UNION ALL SELECT 282 AS race, '호수위오리' AS nickname, '호수 옆에서 페이스 조절' AS title, '물결 보고 멍 때리다 첫 1km가 평소보다 한참 느렸어요. 덕분에 뒤가 편했습니다.' AS content, 10951 AS delay_minutes, 70 AS views
    UNION ALL SELECT 282 AS race, '달리는유자' AS nickname, '5K 앞머리 실종' AS title, '출발 전엔 멀쩡했는데 도착해서 찍은 사진은 앞머리가 쉼표 하나로 뭉쳤네요 ㅠ' AS content, 6734 AS delay_minutes, 131 AS views
    UNION ALL SELECT 282 AS race, '낚시와산책' AS nickname, '우리 부부 강릉 여행 규칙' AS title, '하루는 남편 낚시 하루는 제 달리기. 이번엔 남편도 5km 신청하더니 이쪽이 더 재밌대요.' AS content, 2517 AS delay_minutes, 13 AS views
    UNION ALL SELECT 282 AS race, '아아두잔' AS nickname, '커피는 조금만' AS title, '긴장 풀겠다고 아침에 아아 두 잔 마셨다가 화장실 위치만 줄줄 외우고 왔습니다.' AS content, 9820 AS delay_minutes, 74 AS views
    -- 대회 327 · 후기 8개
    UNION ALL SELECT 327 AS race, '봄내살이' AS nickname, '20km라서 골랐어요' AS title, '하프보다 조금 짧은 게 뭐 그리 다를까 했는데 막판에 다리가 풀려서 딱 여기까지가 좋았습니다. 춘천 시내에서 이런 거리 뛸 일이 또 있을까요.' AS content, 6593 AS delay_minutes, 44 AS views
    UNION ALL SELECT 327 AS race, '오후네시' AS nickname, '시청 앞 지나갈 때마다' AS title, '늘 버스 기다리던 데서 다 같이 준비운동 하는 게 신기했어요. 출근길 생각날까 봐 걱정한 건 기우였음.' AS content, 2410 AS delay_minutes, 85 AS views
    UNION ALL SELECT 327 AS race, '김춘식' AS nickname, '시청 앞 응원단' AS title, '친구들이 제 고등학교 졸업 사진을 뽑아 왔어요. 얼른 그 앞을 벗어나려고 초반 최고 속도 찍었습니다.' AS content, 5603 AS delay_minutes, 135 AS views
    UNION ALL SELECT 327 AS race, '막판스퍼트' AS nickname, '춘천에서 20까지' AS title, '연습으로 15까지는 가봤는데 그 다음부터는 진짜 한 발씩 갔네요. 19 알림이 그렇게 반가울 수가.' AS content, 491 AS delay_minutes, 17 AS views
    UNION ALL SELECT 327 AS race, '가족랭킹' AS nickname, '봄내 10km 가족 대결' AS title, '매형을 이겼는데 누나한테 졌습니다. 집안 서열은 여전하네요.' AS content, 7794 AS delay_minutes, 78 AS views
    UNION ALL SELECT 327 AS race, '막국수사리' AS nickname, '동네 한복판에서 뛰니' AS title, '건물 하나 지날 때마다 아는 밥집 보여서 배고팠어요. 끝나자마자 막국수 먹으러 갔습니다.' AS content, 3577 AS delay_minutes, 139 AS views
    UNION ALL SELECT 327 AS race, '쥬니맘' AS nickname, '내 첫 대회는 봄내' AS title, '5킬로 완주하고 아들한테 전화했는데 첫마디가 엄마 몇 등 했어 ㅋㅋ 엄마도 몰라.' AS content, 10880 AS delay_minutes, 21 AS views
    UNION ALL SELECT 327 AS race, '끈단단히' AS nickname, '출발 직전 끈 점검' AS title, '시청 근처에서 신발끈 고쳐 매는데 옆 분이 이중 매듭 알려주셨어요. 이번엔 끝까지 안 풀렸습니다.' AS content, 6663 AS delay_minutes, 82 AS views
    -- 대회 339 · 후기 5개
    UNION ALL SELECT 339 AS race, '둘이서천천히' AS nickname, '11K 커플런의 교훈' AS title, '같이 뛰자던 사람이 옥계해변에서부터 신나서 먼저 가더라고요. 제가 차 키 들고 있다고 하니까 돌아옴 ㅋㅋ' AS content, 3987 AS delay_minutes, 126 AS views
    UNION ALL SELECT 339 AS race, '파도소리' AS nickname, '바람 소리까지 녹음됐네요' AS title, '헌화로에서 짧게 영상 남겼는데 제 헉헉대는 소리랑 바람밖에 안 들려요. 화면은 진짜 예쁩니다.' AS content, 11324 AS delay_minutes, 3 AS views
    UNION ALL SELECT 339 AS race, '빼빼로데이' AS nickname, '옥계까지 온 이유' AS title, '11km라는 애매한 숫자가 마음에 들어서 신청. 딱 11월 11일에 만난 저희 둘한텐 의미 있었어요.' AS content, 2446 AS delay_minutes, 143 AS views
    UNION ALL SELECT 339 AS race, '바다담기' AS nickname, '헌화로 시선 처리' AS title, '옆으로 고개 돌려 바다 보다가 자꾸 발이 옆으로 가길래 아예 서서 보고 갔습니다.' AS content, 9749 AS delay_minutes, 25 AS views
    UNION ALL SELECT 339 AS race, '물수건' AS nickname, '5키로도 좋던데요' AS title, '거리 짧다고 고민했던 게 무색하게 옥계해변에 한참 더 있다 왔어요. 발 씻을 수건 챙겨 가세요.' AS content, 5532 AS delay_minutes, 86 AS views
    -- 대회 1 · 후기 6개
    UNION ALL SELECT 1 AS race, '망월동산책자' AS nickname, '미사에서 드디어 안 걷고 5K' AS title, '경정공원 산책하다 뛰기 시작한 지 넉 달 만입니다. 맨날 쉬던 벤치 지나칠 때가 제일 뿌듯했어요.' AS content, 3386 AS delay_minutes, 44 AS views
    UNION ALL SELECT 1 AS race, '정대리퇴근해' AS nickname, '마지막 직선이 길어요' AS title, '멀리까지 보여서 다 왔다 싶을 때부터가 고비였습니다. 10km 뛰신 분들 마지막에 어떻게 그렇게 속도를 내시죠?' AS content, 10723 AS delay_minutes, 85 AS views
    UNION ALL SELECT 1 AS race, '하남토끼' AS nickname, '미사 공원 생각보다 큽니다' AS title, '가족들한테 공원에서 보자고 했더니 서로 다른 주차장에서 기다리고 있었음.' AS content, 1315 AS delay_minutes, 147 AS views
    UNION ALL SELECT 1 AS race, '형광별' AS nickname, '10K 후반 추월의 맛' AS title, '초반에 저를 앞서가던 형광 민소매를 마지막에 딱 따라잡았어요. 혼자 라이벌 삼아서 죄송합니다 ㅎㅎ' AS content, 7723 AS delay_minutes, 29 AS views
    UNION ALL SELECT 1 AS race, '일요일버스' AS nickname, '하남까지 버스로' AS title, '환승 한 번이라 편했습니다. 다만 뛰고 돌아갈 때는 버스 정류장 의자가 그렇게 귀하네요.' AS content, 3506 AS delay_minutes, 90 AS views
    UNION ALL SELECT 1 AS race, '생일빵' AS nickname, '생일 선물로 받은 참가권' AS title, '동생한테 갖고 싶은 거 없다 했더니 같이 뛸 기회를 줬습니다. 내년엔 그냥 케이크로 부탁한다.' AS content, 10809 AS delay_minutes, 151 AS views
    -- 대회 2 · 후기 7개
    UNION ALL SELECT 2 AS race, '별내곰' AS nickname, '도농까지 자전거로' AS title, '워밍업 삼아 자전거 타고 가서 10km 뛰고 왔습니다. 집에 올 때 오르막에서 결국 내려서 끌고 왔네요.' AS content, 7980 AS delay_minutes, 126 AS views
    UNION ALL SELECT 2 AS race, '다섯발짝' AS nickname, '5키로 29분대!' AS title, '남양주에서 첫 30분 컷. 끝나고 인증샷 찍는데 숨차서 손가락으로 2랑 9만 만들었네요.' AS content, 3797 AS delay_minutes, 3 AS views
    UNION ALL SELECT 2 AS race, '육공부부' AS nickname, '도농에서 환갑 기념' AS title, '남편 예순 기념으로 둘이 합쳐 10km 채우고 왔습니다. 내년엔 각자 10이 목표입니다.' AS content, 6592 AS delay_minutes, 33 AS views
    UNION ALL SELECT 2 AS race, '마라탕후루' AS nickname, '남양주 10K 페이스표' AS title, '손등에 2키로마다 목표 시간 적어 갔습니다. 땀 닦고 나니 얼굴로 옮겨가 있더군요.' AS content, 2375 AS delay_minutes, 94 AS views
    UNION ALL SELECT 2 AS race, '끈질긴발목' AS nickname, '운동장에 앉아서 신발 교체' AS title, '새 신발 신고 갈까 하다 늘 신던 걸로 골랐는데 발 편한 게 최고네요. 물집 없이 잘 마침.' AS content, 9678 AS delay_minutes, 155 AS views
    UNION ALL SELECT 2 AS race, '느릿한산책' AS nickname, '뒤에서 출발해 보니' AS title, '5K 처음 나오는 분들이 서로 격려하면서 달리는 분위기가 좋았어요. 마지막에 저까지 같이 파이팅 했습니다.' AS content, 5461 AS delay_minutes, 37 AS views
    UNION ALL SELECT 2 AS race, '도농역장' AS nickname, '저스트런 두 번째' AS title, '지난번엔 보관할 짐이 많아 정신없어서 이번엔 허리벨트 하나로 끝냈어요. 훨씬 홀가분했습니다.' AS content, 1244 AS delay_minutes, 98 AS views
    -- 대회 3 · 후기 8개
    UNION ALL SELECT 3 AS race, '엄마도뛴다' AS nickname, '화성 가족런 셋이서' AS title, '막내가 중간에 힘들다고 할까 봐 초콜릿 챙겨 갔는데 제가 먹었어요. 마지막엔 애가 제 손 끌고 들어갔습니다.' AS content, 1054 AS delay_minutes, 44 AS views
    UNION ALL SELECT 3 AS race, '반송동철수' AS nickname, '효 마라톤 이름값 했어요' AS title, '어머니랑 5km 걸어도 좋다고 나갔는데 어머니가 자꾸 뛰자고 하심. 내년엔 동생네까지 여섯 명 맞춰 보려고요.' AS content, 8391 AS delay_minutes, 85 AS views
    UNION ALL SELECT 3 AS race, '향남사거리' AS nickname, '우리는 6인 가족런' AS title, '단체사진에서 여섯 명 전부 눈 뜬 사진 찾기가 완주보다 어렵네요. 할머니가 액자 주문하셨대요.' AS content, 4208 AS delay_minutes, 126 AS views
    UNION ALL SELECT 3 AS race, '느린우체통' AS nickname, '커플 5K 신청하신 분들' AS title, '저희는 걷는 속도부터 달라 전날 동네에서 맞춰 보고 왔어요. 손잡고 골인하자는 약속 지켰습니다.' AS content, 10670 AS delay_minutes, 3 AS views
    UNION ALL SELECT 3 AS race, '우동한그릇' AS nickname, '하프 뛰고 다시 출발선으로' AS title, '가족들이 찍어 놓은 출발 영상 보니 제가 제일 신나게 손 흔들고 있더라고요. 결승 사진은 차마 못 올리겠어요.' AS content, 6487 AS delay_minutes, 44 AS views
    UNION ALL SELECT 3 AS race, '경기남부82' AS nickname, '화성 주차하고 걸어갈 때' AS title, '경기타운 안에서도 꽤 걸어야 해서 내린 곳을 지도에 찍어 뒀습니다. 끝나고 차 찾을 때 유용했어요.' AS content, 2304 AS delay_minutes, 85 AS views
    UNION ALL SELECT 3 AS race, '세아이와나' AS nickname, '가족런 나름의 규칙' AS title, '제일 느린 사람보다 열 걸음 이상 앞서가지 않기. 막판엔 제가 기준이 될 줄은 몰랐습니다.' AS content, 9641 AS delay_minutes, 126 AS views
    UNION ALL SELECT 3 AS race, '사위사랑' AS nickname, '화성에서 장인어른과' AS title, '두 분만 다녀오라는 아내 말에 어색할까 걱정했는데 군대 얘기 한 번에 5km 순삭이네요.' AS content, 8547 AS delay_minutes, 159 AS views
    -- 대회 290 · 후기 10개
    UNION ALL SELECT 290 AS race, '밤열한시' AS nickname, '날짜가 바뀐 10km' AS title, '미사에서 밤에 뛰는 건 처음입니다. 출발한 날이랑 운동 저장한 날이 달라서 하루 빠진 줄 알고 한참 뒤졌어요.' AS content, 4018 AS delay_minutes, 3 AS views
    UNION ALL SELECT 290 AS race, '야근탈출' AS nickname, '늦은 저녁은 피할걸' AS title, '밤에 달린다고 퇴근하고 국수 한 그릇 비우고 갔더니 계속 부대꼈습니다. 경정공원 밤공기는 진짜 좋았는데 아깝다.' AS content, 11355 AS delay_minutes, 44 AS views
    UNION ALL SELECT 290 AS race, '낮잠자두' AS nickname, '점심에 낮잠 필수' AS title, '늦게 출발하는 골드러시라 두 시간 자고 나왔습니다. 다 뛰고 나니 오히려 눈이 말똥말똥.' AS content, 3435 AS delay_minutes, 41 AS views
    UNION ALL SELECT 290 AS race, '물빛미사' AS nickname, '미사 야간 첫 참가' AS title, '경정공원 불빛 물에 비친 거 보고 다들 감탄했어요. 카메라가 눈만큼 못 담는 게 아쉽네요.' AS content, 10738 AS delay_minutes, 102 AS views
    UNION ALL SELECT 290 AS race, '계란두알' AS nickname, '야식 약속이 큰 힘' AS title, '친구가 끝나고 라면 먹자고 해서 마지막 2키로는 계란 넣을까 말까만 생각했습니다.' AS content, 6521 AS delay_minutes, 163 AS views
    UNION ALL SELECT 290 AS race, '자정산책' AS nickname, '자정을 넘긴 운동 기록' AS title, '금요일도 아닌데 자정 넘겨 밖에 있는 게 얼마 만인지. 열심히 놀다 온 기분이에요.' AS content, 2304 AS delay_minutes, 45 AS views
    UNION ALL SELECT 290 AS race, '안경잡이태훈' AS nickname, '안경 쓰시는 분들' AS title, '밤에 땀 묻은 렌즈로 조명 보니까 빛이 번져서 중간에 닦고 갔어요. 작은 수건 유용했습니다.' AS content, 9607 AS delay_minutes, 106 AS views
    UNION ALL SELECT 290 AS race, '카풀원정대' AS nickname, '골드러시 귀가 작전' AS title, '일행 넷이 차 한 대로 움직였어요. 막차 시간 안 봐도 되니 마음 편하더군요.' AS content, 5390 AS delay_minutes, 167 AS views
    UNION ALL SELECT 290 AS race, '졸린눈' AS nickname, '밤 열 시의 준비운동' AS title, '평소면 누워서 폰 볼 시간에 공원에서 제자리 뛰기라니. 엄마한테 사진 보냈더니 안 자냐고 답 왔네요.' AS content, 1173 AS delay_minutes, 49 AS views
    UNION ALL SELECT 290 AS race, '반짝팔찌' AS nickname, '팔에 찬 반사띠' AS title, '동생이 제 거 찍어 준다더니 영상에 빛나는 팔만 둥둥 떠다녀요. 덕분에 금방 알아봤다네요.' AS content, 8476 AS delay_minutes, 110 AS views
    -- 대회 278 · 후기 5개
    UNION ALL SELECT 278 AS race, '처인구민' AS nickname, '시청까지 가볍게 조깅' AS title, '용인시청이 집에서 가까워서 뛰어갔습니다. 갈 때 2km가 본 경기 5km보다 빨랐네요. 힘 어디다 쓰고 온 건지.' AS content, 537 AS delay_minutes, 85 AS views
    UNION ALL SELECT 278 AS race, '단팥소보로' AS nickname, '첫 커플런 성공' AS title, '남편이 자꾸 시계 보길래 아예 화면 가려 버렸어요. 덕분에 얘기하면서 5키로 같이 들어왔습니다.' AS content, 7874 AS delay_minutes, 126 AS views
    UNION ALL SELECT 278 AS race, '안전핀하나' AS nickname, '용인시청 앞 첫 단추' AS title, '출발 전에 번호표 거꾸로 단 걸 초등학생이 알려줬어요. 꼬마 선생님 고마워요.' AS content, 3364 AS delay_minutes, 171 AS views
    UNION ALL SELECT 278 AS race, '냉장고달력' AS nickname, '10키로 훈련 일지 마감' AS title, '냉장고에 붙여 둔 여덟 주짜리 표에 마지막 동그라미 쳤습니다. 그 옆에 완주 사진도 붙이려고요.' AS content, 10667 AS delay_minutes, 53 AS views
    UNION ALL SELECT 278 AS race, '우리각자' AS nickname, '우리 집은 각자 뛰기' AS title, '부부라도 속도 다르면 따로 가는 게 평화롭습니다. 만나서 서로 기록 칭찬까지 해 줌.' AS content, 6450 AS delay_minutes, 114 AS views
    -- 대회 262 · 후기 3개
    UNION ALL SELECT 262 AS race, '의령망개' AS nickname, '망개떡은 완주 뒤에' AS title, '의령 와서 떡부터 사 놓고 하프 뛰었어요. 후반에는 차에 있는 떡 생각만 났습니다.' AS content, 3691 AS delay_minutes, 3 AS views
    UNION ALL SELECT 262 AS race, '열일곱바퀴' AS nickname, '아들이랑 학생부 일반부 따로' AS title, '같은 5km면 비슷하게 들어오겠지 했는데 아들이 먼저 씻고 나올 기세더군요. 공설운동장에서 한참 기다렸답니다.' AS content, 11028 AS delay_minutes, 44 AS views
    UNION ALL SELECT 262 AS race, '맏형의위엄' AS nickname, '의령에서 형제 대결' AS title, '동생이 먼저 들어오는 건 예상했는데 공설운동장에서 신발까지 갈아 신고 기다릴 줄은 몰랐네요.' AS content, 2233 AS delay_minutes, 175 AS views
    -- 대회 266 · 후기 2개
    UNION ALL SELECT 266 AS race, '초록계단' AS nickname, '다랑논 앞에서 기록 포기' AS title, '남해까지 와서 땅만 보고 가기 싫어 중간중간 멈춰서 구경했어요. 10km 사진이 지난달 여행 때보다 많네요.' AS content, 1085 AS delay_minutes, 85 AS views
    UNION ALL SELECT 266 AS race, '미조항갈매기' AS nickname, '회룡마을 아침' AS title, '일행이 길을 잘못 들어서 마을 도착하자마자 뛰었습니다. 다음에는 전날 근처에서 자고 여유 있게 출발하려고요.' AS content, 8422 AS delay_minutes, 126 AS views
    -- 대회 273 · 후기 3개
    UNION ALL SELECT 273 AS race, '딸기꼭지' AS nickname, '거창에서 빨간 옷 입은 날' AS title, '드레스코드 맞춘다고 친구들이랑 빨간 티에 초록 양말 신고 갔어요. 따로 찍은 사진보다 넷이 같이 찍은 게 훨씬 귀엽습니다.' AS content, 1924 AS delay_minutes, 3 AS views
    UNION ALL SELECT 273 AS race, '서현이네' AS nickname, '베리베리런 덕에 생긴 취미' AS title, '딸기 좋아하는 동생 꼬셔서 같이 다녀왔는데 월요일에 먼저 뛰러 가자고 연락 왔네요. 이걸 노렸지!' AS content, 9261 AS delay_minutes, 44 AS views
    UNION ALL SELECT 273 AS race, '코바늘취미' AS nickname, '딸기 핀 하나씩' AS title, '거창 가기 전에 동생이 뜨개질로 만든 딸기 달고 뛰었어요. 어디서 받냐고 몇 분이 물으셔서 괜히 뿌듯.' AS content, 9536 AS delay_minutes, 57 AS views
    -- 대회 295 · 후기 9개
    UNION ALL SELECT 295 AS race, '물금너구리' AS nickname, '가산수변공원에서 10K' AS title, '양산 살면서도 이쪽은 처음 와 봐요. 혼자 뛰던 길이 지겨웠는데 주말에 종종 이리로 오려고요.' AS content, 2198 AS delay_minutes, 85 AS views
    UNION ALL SELECT 295 AS race, '쫑알쫑알' AS nickname, '말하면서 뛰는 속도' AS title, '친구랑 얘기하면서 가자는 약속은 2키로쯤 깨졌습니다. 둘 다 조용해지고 발소리만 들려서 웃겼어요.' AS content, 9535 AS delay_minutes, 126 AS views
    UNION ALL SELECT 295 AS race, '물금이웃' AS nickname, '가산에서 만난 이웃' AS title, '같은 동 사시는 분을 양산 대회에서 처음 인사했네요. 이제 엘리베이터에서 할 얘기가 생겼습니다.' AS content, 5319 AS delay_minutes, 118 AS views
    UNION ALL SELECT 295 AS race, '그늘한칸' AS nickname, '수변공원 햇살' AS title, '그늘에 있을 땐 몰랐는데 달리기 시작하니 금방 더워졌어요. 얇은 옷으로 갈아입고 나오길 잘했습니다.' AS content, 1102 AS delay_minutes, 179 AS views
    UNION ALL SELECT 295 AS race, '선두구경꾼' AS nickname, '5K 끝나고 한참 구경' AS title, '10키로 선두 들어오는 걸 가까이서 처음 봤습니다. 발이 땅에 머무는 시간이 저랑 아예 달라요.' AS content, 8405 AS delay_minutes, 61 AS views
    UNION ALL SELECT 295 AS race, '양산큰딸' AS nickname, '양산에서 신기록 하나' AS title, '가족 중 가장 빠른 10km 기록을 제가 가져왔습니다. 아빠가 다음 대회 알아보는 중이래요.' AS content, 4188 AS delay_minutes, 122 AS views
    UNION ALL SELECT 295 AS race, '미라클선데이' AS nickname, '아침잠과 맞바꾼 주말' AS title, '알람 세 개 맞춰 놓고 갔는데 다 뛰고 집에 와도 오전이라 신기. 주말이 길어졌어요.' AS content, 10596 AS delay_minutes, 183 AS views
    UNION ALL SELECT 295 AS race, '핀네개' AS nickname, '강바람에 날아갈 뻔' AS title, '배번호 아랫부분 안 고정했더니 내내 펄럭거려서 손으로 잡고 뛰었습니다. 핀은 네 개 다 씁시다.' AS content, 6379 AS delay_minutes, 65 AS views
    UNION ALL SELECT 295 AS race, '재잘이네' AS nickname, 'JUST RUN 이름대로' AS title, '이어폰 두고 와서 그냥 달렸어요. 물가에서 새 소리 들으며 가는 것도 꽤 괜찮더군요.' AS content, 2162 AS delay_minutes, 126 AS views
    -- 대회 318 · 후기 9개
    UNION ALL SELECT 318 AS race, '산타는직장인' AS nickname, 'P27 선택 잘했네요' AS title, '거제 오기 전엔 P37 할걸 싶었는데 오르막 두 번 겪고 마음 싹 바뀌었습니다. 내려올 때 허벅지가 덜덜 떨렸어요.' AS content, 3912 AS delay_minutes, 3 AS views
    UNION ALL SELECT 318 AS race, '돌멩이수집가' AS nickname, 'P15도 만만치 않음' AS title, '로드 15 생각하고 왔다가 크게 배웠습니다. 케이블카 쪽에서 위를 올려다보니 제가 저길 다녀왔다는 게 안 믿겼어요.' AS content, 11249 AS delay_minutes, 44 AS views
    UNION ALL SELECT 318 AS race, '케이블카타고싶다' AS nickname, 'P37 마치고 신발 벗으니' AS title, '양말 색이 아예 바뀌어 있네요. 거제 흙길 실컷 누비고 왔습니다. 게이터 하고 오신 분들이 부러웠어요.' AS content, 7066 AS delay_minutes, 85 AS views
    UNION ALL SELECT 318 AS race, '파노라마J' AS nickname, 'P62 끝에 남은 것' AS title, '배낭 어깨끈 자국 두 줄이랑 거제 바다 사진 세 장. 힘들다고 투덜댄 것치고는 또 가고 싶습니다.' AS content, 9465 AS delay_minutes, 8 AS views
    UNION ALL SELECT 318 AS race, '섬너머산' AS nickname, '케이블카 아래서 위를 보니' AS title, '출발 전엔 저 위까지 언제 가나 싶었는데 어느새 바다가 저 아래더라고요. P27 잘 다녀왔습니다.' AS content, 5248 AS delay_minutes, 69 AS views
    UNION ALL SELECT 318 AS race, '느긋한염소' AS nickname, '거제 내리막에서 양보' AS title, '좁은 길에서 뒤에 빠른 분 오면 먼저 보내고 쉬었어요. 덕분에 숨 고를 핑계가 생겼네요.' AS content, 1031 AS delay_minutes, 130 AS views
    UNION ALL SELECT 318 AS race, '형바라기' AS nickname, 'P100 기다린 가족 입장' AS title, '저는 P15 끝내고 형을 기다렸는데 기다리는 것도 체력전입니다. 형 들어올 때 목이 다 쉬게 소리 질렀어요.' AS content, 8334 AS delay_minutes, 12 AS views
    UNION ALL SELECT 318 AS race, '돌멩이하나' AS nickname, '진흙보다 무서운 잔돌' AS title, '발에 뭐 들어간 느낌이 나면 바로 털어야겠어요. 참고 내려오다 양말에 구멍 하나 냈습니다.' AS content, 4117 AS delay_minutes, 73 AS views
    UNION ALL SELECT 318 AS race, '참치마요' AS nickname, '산에서 먹은 주먹밥' AS title, '단것만 챙기다 이번에 김 주먹밥 작게 싸 왔는데 P37 중간에 제일 먼저 동났습니다.' AS content, 11420 AS delay_minutes, 134 AS views
    -- 대회 248 · 후기 10개
    UNION ALL SELECT 248 AS race, '경주빵한봉' AS nickname, '꽃잎이 신발 속까지' AS title, '경주 벚꽃 보러 몇 번 왔는데 달리면서 보니 또 다르네요. 집에서 깔창 빼다 분홍 꽃잎 한 장 발견했어요.' AS content, 4888 AS delay_minutes, 126 AS views
    UNION ALL SELECT 248 AS race, '보문동느림보' AS nickname, '하프보다 길었던 귀갓길' AS title, '뛸 때는 기분 좋았는데 끝나고 일행이랑 엇갈려서 한참 걸었어요. 보덕동 쪽에서 만날 분들은 건물 입구까지 정해 두세요.' AS content, 705 AS delay_minutes, 3 AS views
    UNION ALL SELECT 248 AS race, '봄비그친뒤' AS nickname, '경주 숙소 잡을 때 참고' AS title, '지도에서 보문 쪽 가깝다고 생각했는데 걸어가기는 애매했어요. 내년엔 아예 출발지까지 도보 경로부터 보고 예약하려고요.' AS content, 8042 AS delay_minutes, 44 AS views
    UNION ALL SELECT 248 AS race, '민트초코런' AS nickname, '벚꽃보다 사람 구경' AS title, '친구랑 분홍색으로 맞춰 입으면 눈에 잘 띄겠지 했는데 다들 같은 생각이었나 봐요 ㅋㅋ' AS content, 3859 AS delay_minutes, 85 AS views
    UNION ALL SELECT 248 AS race, '반월성야옹' AS nickname, '경주 10키로 후반에 힘냈어요' AS title, '앞에 가시던 분 등에 손글씨로 응원 문구가 붙어 있었어요. 읽으려고 바짝 따라가다 보니 이번 시즌 최고 기록입니다.' AS content, 11196 AS delay_minutes, 126 AS views
    UNION ALL SELECT 248 AS race, '꾸준할결심' AS nickname, '벚꽃길에선 이어폰 빼기' AS title, '한쪽 빼고 뛰다 나중엔 아예 주머니에 넣었어요. 사람들 박수 소리에 맞춰 뛰는 재미가 있더군요.' AS content, 7013 AS delay_minutes, 3 AS views
    UNION ALL SELECT 248 AS race, '경주최씨' AS nickname, '가방 찾는 곳이 헷갈렸어요' AS title, '다 뛰고 나니 정신이 없어서 맡긴 곳 반대편으로 갔습니다. 입구 사진 한 장 찍어 두면 좋겠더라고요.' AS content, 1955 AS delay_minutes, 44 AS views
    UNION ALL SELECT 248 AS race, '벚꽃엔딩아님' AS nickname, '올해도 언니랑 한 장' AS title, '작년에 섰던 나무를 사진 보며 겨우 찾았어요. 올해는 둘 다 5분씩 줄이고 얼굴이 한결 멀쩡합니다.' AS content, 9292 AS delay_minutes, 85 AS views
    UNION ALL SELECT 248 AS race, '신경주역' AS nickname, '하프 뛰고 바로 기차는 무리' AS title, '여유 있게 잡았다고 생각했는데 씻고 밥 먹고 이동하니 빠듯했습니다. 경주역에서 또 뛰었네요.' AS content, 5109 AS delay_minutes, 126 AS views
    UNION ALL SELECT 248 AS race, '은하수76' AS nickname, '첫 5K 무사히 마쳤습니다' AS title, '걷는 분들도 계셔서 부담 덜고 출발했어요. 꽃잎 밟는 소리까지 기억해 두고 싶었던 아침이었습니다.' AS content, 926 AS delay_minutes, 3 AS views
    -- 대회 255 · 후기 10개
    UNION ALL SELECT 255 AS race, '해병대아님' AS nickname, '종합운동장 근처에서 길 잃음' AS title, '포항 사는 친구만 믿고 따라갔다가 몸풀기 제대로 했습니다. 하프 출발 전부터 만 보 채울 뻔.' AS content, 6823 AS delay_minutes, 44 AS views
    UNION ALL SELECT 255 AS race, '포항댁영희' AS nickname, '아침 운동반 첫 단체 출전' AS title, '매일 다섯 명이 모여 걷다가 통일기원 5km 신청했어요. 마지막 분 들어오실 때 다 같이 이름 불러 드렸습니다.' AS content, 2640 AS delay_minutes, 85 AS views
    UNION ALL SELECT 255 AS race, '할매팬클럽' AS nickname, '포항에서 첫 가족 응원' AS title, '결승 근처에서 할머니가 우산 들고 기다리셨어요. 손 한번 흔들었더니 동네방네 자랑하셨다고.' AS content, 6308 AS delay_minutes, 16 AS views
    UNION ALL SELECT 255 AS race, '무알콜맥주' AS nickname, '하프 2주 전부터 금주' AS title, '약속 다 미루고 준비했는데 1분 줄었네요. 이 1분이 뭐라고 저녁 내내 기록표만 봤습니다.' AS content, 2091 AS delay_minutes, 77 AS views
    UNION ALL SELECT 255 AS race, '긴팔원숭이' AS nickname, '운동장 봄바람' AS title, '운동장에선 쌀쌀해서 긴팔 입었는데 2키로 만에 허리에 묶었어요. 사진에선 치마처럼 나왔네.' AS content, 9394 AS delay_minutes, 138 AS views
    UNION ALL SELECT 255 AS race, '등번호열둘' AS nickname, '다른 팀 응원도 받았어요' AS title, '제가 힘들어 보였는지 모르는 분들이 제 배번호 부르면서 박수 쳐 주셨어요. 꽤 먼 데까지 들렸습니다.' AS content, 5177 AS delay_minutes, 20 AS views
    UNION ALL SELECT 255 AS race, '이긴사람운전' AS nickname, '아내가 고른 포항 코스' AS title, '전 10km 뛰고 아내는 5km 다녀와서 만나기로 했어요. 먼저 들어온 사람이 운전하기로 한 건 잘한 결정입니다.' AS content, 960 AS delay_minutes, 81 AS views
    UNION ALL SELECT 255 AS race, '접이식방석' AS nickname, '첫 참가 준비물 하나' AS title, '종합운동장 바닥에 앉아 신발 갈아 신을 때 작은 방석이 요긴했습니다. 다음에도 챙겨갈래요.' AS content, 8263 AS delay_minutes, 142 AS views
    UNION ALL SELECT 255 AS race, '총무박씨' AS nickname, '통일기원 대회 동기 모임' AS title, '고등학교 동기들끼리 신청해서 꼴찌가 커피 샀어요. 제가 샀냐고요? 네.' AS content, 4046 AS delay_minutes, 24 AS views
    UNION ALL SELECT 255 AS race, '일등보단완주' AS nickname, '기록증을 본 아들의 질문' AS title, '엄마는 왜 달리면서 돈을 내냐고 하네요. 한참 설명하다 그냥 재밌어서라고 했습니다.' AS content, 11349 AS delay_minutes, 85 AS views
    -- 대회 345 · 후기 4개
    UNION ALL SELECT 345 AS race, '대게좋아' AS nickname, '고래불 바다 보며 10km' AS title, '영덕은 늘 겨울에만 왔는데 여름 바다 색이 이렇군요. 모자 챙이 자꾸 들려서 나중엔 거꾸로 쓰고 달렸어요.' AS content, 1337 AS delay_minutes, 126 AS views
    UNION ALL SELECT 345 AS race, '오십분벽' AS nickname, '해변 하프 욕심냈네요' AS title, '바다 가까우면 시원할 줄 알았는데 땀이 장난 아니었습니다. 15 넘어서는 페이스 알림 끄고 그냥 완주에 만족했어요.' AS content, 7799 AS delay_minutes, 3 AS views
    UNION ALL SELECT 345 AS race, '고래불바람' AS nickname, '고래불에서 모자 교환' AS title, '제 건 자꾸 벗겨지고 남편 건 너무 조인다길래 바꿔 썼더니 딱입니다. 이대로 소유권 이전.' AS content, 6237 AS delay_minutes, 146 AS views
    UNION ALL SELECT 345 AS race, '휴게소호두' AS nickname, '영덕 내려가는 길에' AS title, '휴게소마다 비슷한 옷차림이라 반가웠어요. 설마 했는데 아침에 본 분을 해변에서 또 만났습니다.' AS content, 2020 AS delay_minutes, 28 AS views
    -- 대회 346 · 후기 9개
    UNION ALL SELECT 346 AS race, '섬마을우체부' AS nickname, '배 타고 와서 뛰는 맛' AS title, '울릉도 가는 배에서부터 배번호 단 가방이 보이니 반갑더라고요. 5km 끝나고는 운동화 그대로 섬 구경 다녔습니다.' AS content, 5056 AS delay_minutes, 44 AS views
    UNION ALL SELECT 346 AS race, '울렁울렁' AS nickname, '울릉 하프 완주 신고' AS title, '배멀미 때문에 전날 저녁을 거의 못 먹었어요. 초반부터 속도를 낮추고 갔더니 오히려 끝에 여력이 남았습니다.' AS content, 873 AS delay_minutes, 85 AS views
    UNION ALL SELECT 346 AS race, '버킷리스트' AS nickname, '울릉도 풀 버킷리스트' AS title, '몇 년째 방 벽에 붙여 둔 목록에서 드디어 하나 지웠습니다. 한동안 섬 사진만 봐도 그때 생각날 것 같네요.' AS content, 9323 AS delay_minutes, 89 AS views
    UNION ALL SELECT 346 AS race, '박옷걸이' AS nickname, '섬으로 가는 짐 꾸리기' AS title, '운동복 널 곳이 마땅치 않아 옷걸이 두 개가 그렇게 아쉬웠어요. 다음 울릉 원정 땐 챙깁니다.' AS content, 5106 AS delay_minutes, 150 AS views
    UNION ALL SELECT 346 AS race, '섬푸른날' AS nickname, '바다가 그렇게 파랄 수가' AS title, '10키로 뛰다 수평선 보느라 속도가 저절로 느려졌습니다. 여행 겸 신청한 거라 대만족.' AS content, 889 AS delay_minutes, 32 AS views
    UNION ALL SELECT 346 AS race, '나혼자원정' AS nickname, '배편부터 잡고 참가' AS title, '같이 오려던 사람들이 일정 조율에 실패해 혼자 왔습니다. 그래도 완주 사진 찍어 줄 동행은 현지에서 생겼어요.' AS content, 8192 AS delay_minutes, 93 AS views
    UNION ALL SELECT 346 AS race, '달구벌곰' AS nickname, '울릉에서 만난 동향 사람' AS title, '말투 듣고 혹시 대구에서 왔냐고 하시더니 옆 동네 분이셨습니다. 육지에서 같이 뛰기로 했어요.' AS content, 3975 AS delay_minutes, 154 AS views
    UNION ALL SELECT 346 AS race, '명이장아찌' AS nickname, '달리고 먹는 명이나물' AS title, '섬에 왔으니 특별한 걸 먹자 해 놓고 결국 공깃밥에 명이나물만 계속 싸 먹었어요. 하프 뒤엔 밥이 최고.' AS content, 11278 AS delay_minutes, 36 AS views
    UNION ALL SELECT 346 AS race, '작아진우리' AS nickname, '문화체험장 앞 단체샷' AS title, '찍어 주신 분이 배경 살리려고 한참을 뒤로 가 주셨습니다. 작게 나온 우리보다 울릉도가 주인공이에요.' AS content, 7061 AS delay_minutes, 97 AS views
    -- 대회 347 · 후기 3개
    UNION ALL SELECT 347 AS race, '철의다리' AS nickname, '송도에서 아들과 한판' AS title, '철강마라톤 학생 5km 나간 아들이 아빠는 10이라 두 배 힘들겠다고 하더군요. 막상 기록 보니 아들 두 배보다도 늦네요.' AS content, 9650 AS delay_minutes, 126 AS views
    UNION ALL SELECT 347 AS race, '물회곱빼기' AS nickname, '골인하고 바로 점심' AS title, '포항수협 쪽에서 출발하는 걸 보고 메뉴는 진작 정해 놨죠. 열심히 달리고 먹는 물회 한 그릇 최고였습니다.' AS content, 5467 AS delay_minutes, 3 AS views
    UNION ALL SELECT 347 AS race, '송도아침' AS nickname, '송도 바닷가 뛰는 토박이' AS title, '늘 저녁에만 보던 회센터 근처가 러너들로 가득하니 낯설었어요. 이른 시간에 보는 바다도 좋네요.' AS content, 1949 AS delay_minutes, 158 AS views
    -- 대회 270 · 후기 3개
    UNION ALL SELECT 270 AS race, '오월의편지' AS nickname, '5.18km를 걸음 섞어' AS title, '어머니와 민주묘지에 들렀다 왔습니다. 평소엔 기록부터 확인하는데 오늘은 집에 와서야 시계를 봤네요.' AS content, 5604 AS delay_minutes, 44 AS views
    UNION ALL SELECT 270 AS race, '평일조깅' AS nickname, '오래 기억할 광주 10km' AS title, '혼자 신청해 조용히 다녀왔어요. 돌아가는 차에서 아버지한테 오늘 어디서 달렸는지 말씀드리니 한참 이야기를 해 주셨습니다.' AS content, 546 AS delay_minutes, 85 AS views
    UNION ALL SELECT 270 AS race, '기억의숲' AS nickname, '조용히 다녀온 오월' AS title, '10km 뛰고 바로 집에 가려다가 민주묘지에 조금 더 머물렀습니다. 다음에는 아이와 함께 오고 싶어요.' AS content, 7883 AS delay_minutes, 126 AS views
    -- 대회 291 · 후기 4개
    UNION ALL SELECT 291 AS race, '금남로기억' AS nickname, '전남대에서 출발하며' AS title, '학창 시절 다녔던 길을 딸과 함께 달렸어요. 도청 가는 길이라는 이름 덕분에 집에서도 오월에 관한 대화가 이어졌습니다.' AS content, 10900 AS delay_minutes, 3 AS views
    UNION ALL SELECT 291 AS race, '소금꽃' AS nickname, '5.18을 시계에 남겼습니다' AS title, '평소처럼 5에서 끌 뻔했는데 오늘은 마지막 180미터까지 꼭 채우고 싶더라고요.' AS content, 6717 AS delay_minutes, 44 AS views
    UNION ALL SELECT 291 AS race, '저녁노을빛' AS nickname, '함께 걸어 준 친구' AS title, '전남대에서부터 제 걸음에 맞춰 준 친구에게 고맙습니다. 둘이 도청 가는 길을 다시 걸어 보기로 했어요.' AS content, 9252 AS delay_minutes, 40 AS views
    UNION ALL SELECT 291 AS race, '전대후문' AS nickname, '짧은 거리 긴 여운' AS title, '5.18km가 끝나고도 한참 대화를 나눴어요. 광주에서 자란 제게는 올해 가장 기억에 남을 달리기였습니다.' AS content, 5035 AS delay_minutes, 101 AS views
    -- 대회 312 · 후기 3개
    UNION ALL SELECT 312 AS race, '풍암동야옹' AS nickname, '월드컵경기장 앞 10K' AS title, '집 앞 코스인데 배번호 하나 달았다고 심박이 이렇게 오르나요. 3km 지나서야 평소 리듬이 돌아왔어요.' AS content, 9734 AS delay_minutes, 85 AS views
    UNION ALL SELECT 312 AS race, '은빛운동화' AS nickname, '광주에서 1시간 벽 넘김' AS title, '59분 48초. 시계 누르는 손이 떨려서 랩 버튼만 두 번 눌렀습니다 ㅎㅎ' AS content, 5551 AS delay_minutes, 126 AS views
    UNION ALL SELECT 312 AS race, '광주맑음' AS nickname, '광주 더레이스 첫 출전' AS title, '연습을 트레드밀로만 하다 밖에 나오니 속도 맞추기가 어렵더군요. 그래도 월드컵경기장 앞에서 시작하는 맛이 있었습니다.' AS content, 818 AS delay_minutes, 162 AS views
    -- 대회 319 · 후기 10개
    UNION ALL SELECT 319 AS race, '한층만더' AS nickname, '광주대 계단에서 협상' AS title, '한 층만 더 가고 쉬자고 저랑 계속 협상했습니다. 2.1km 보고 가볍게 생각했던 과거의 나 반성해라.' AS content, 10573 AS delay_minutes, 3 AS views
    UNION ALL SELECT 319 AS race, '계단은한칸씩' AS nickname, '수직 마라톤 다음 날' AS title, '학교에서 계단 두 칸씩 오르던 버릇 나와서 초반에 퍼졌습니다. 오늘 출근길엔 엘리베이터만 탔어요.' AS content, 6390 AS delay_minutes, 44 AS views
    UNION ALL SELECT 319 AS race, '허벅지살려' AS nickname, '계단에서 손을 어디에' AS title, '처음엔 팔 휘두르고 갔는데 나중엔 양손으로 제 허벅지를 밀면서 올라갔습니다. 웃을 힘도 없었어요.' AS content, 8121 AS delay_minutes, 44 AS views
    UNION ALL SELECT 319 AS race, '2점1' AS nickname, '짧아서 더 매운 2.1' AS title, '운동 앱에 찍힌 거리 보고 동생이 왜 벌써 왔냐길래 내년에 같이 가자고 했습니다.' AS content, 3904 AS delay_minutes, 105 AS views
    UNION ALL SELECT 319 AS race, '캠퍼스투어' AS nickname, '광주대 후배랑 나란히' AS title, '동아리 후배한테 학교 구경 제대로 시켜 달랬더니 수직 마라톤을 소개해 주더군요. 잊을 수 없는 캠퍼스 투어였습니다.' AS content, 11207 AS delay_minutes, 166 AS views
    UNION ALL SELECT 319 AS race, '숫자세기' AS nickname, '층수 세다가 놓침' AS title, '머릿속으로 숫자 세면 좀 덜 힘들 줄 알았어요. 중간부터는 같은 숫자만 계속 세고 있었네요.' AS content, 6990 AS delay_minutes, 48 AS views
    UNION ALL SELECT 319 AS race, '햄스트링K' AS nickname, '평지 연습만 한 결과' AS title, '숨보다 앞벅지가 먼저 비명을 지르네요. 뛰던 자세 그대로 올라가려 했던 게 패인인 듯.' AS content, 2773 AS delay_minutes, 109 AS views
    UNION ALL SELECT 319 AS race, '한계단더' AS nickname, '아파트 계단파의 도전' AS title, '매일 집까지 걸어 올라가는 사람인데도 여긴 달랐어요. 앞사람 속도에 자꾸 휘말리더라고요.' AS content, 9181 AS delay_minutes, 170 AS views
    UNION ALL SELECT 319 AS race, '가벼운양손' AS nickname, '짐은 최대한 가볍게' AS title, '손에 물병 든 게 은근 거슬렸습니다. 수직은 양손 자유롭게 가는 게 제일 편하네요.' AS content, 4964 AS delay_minutes, 52 AS views
    UNION ALL SELECT 319 AS race, '심박주의보' AS nickname, '광주대에서 찍은 최고 심박' AS title, '2.1km 기록에 심박 그래프가 무슨 로켓 발사 같음. 저녁에 가족들한테 보여 주니 다들 웃었습니다.' AS content, 747 AS delay_minutes, 113 AS views
    -- 대회 500 · 후기 7개
    UNION ALL SELECT 500 AS race, '서석대구름' AS nickname, '무등산 16K의 마지막 3km' AS title, '올라갈 땐 괜찮았는데 내리막에서 발가락이 앞에 닿아 속도를 못 냈어요. 다음엔 끈을 다시 묶고 내려가야겠습니다.' AS content, 9407 AS delay_minutes, 85 AS views
    UNION ALL SELECT 500 AS race, '등산화벗고' AS nickname, '36 끝내니 해방감이' AS title, '무등산은 익숙해서 자신 있었는데 달리는 사람 따라가다간 큰일 나겠더라고요. 중간부터 제 걸음으로 바꾸고 경치도 좀 봤습니다.' AS content, 5224 AS delay_minutes, 126 AS views
    UNION ALL SELECT 500 AS race, '구름비행' AS nickname, '무등산 47 마친 소감' AS title, '마지막 몇 킬로는 경사 조금만 있어도 한숨부터 나오더군요. 다 지나고 나니 산에서 본 구름만 기억납니다.' AS content, 8050 AS delay_minutes, 174 AS views
    UNION ALL SELECT 500 AS race, '여분한켤레' AS nickname, '16도 산은 산' AS title, '친구가 챙겨 준 여벌 양말을 반쯤 갔을 때 꺼냈어요. 그 작은 봉지가 그렇게 고마울 줄이야.' AS content, 3833 AS delay_minutes, 56 AS views
    UNION ALL SELECT 500 AS race, '오래된등산객' AS nickname, '광주 내려와서 첫 트레일' AS title, '등산할 때 쉬던 자리에서 이번에도 쉬었습니다. 습관 무섭네요.' AS content, 11136 AS delay_minutes, 117 AS views
    UNION ALL SELECT 500 AS race, '양보감사' AS nickname, '길 비켜 주시던 분들' AS title, '올라가며 마주친 등산객들이 힘내라고 길을 내주셨어요. 숨이 차서 인사를 못 드린 분들이 마음에 걸립니다.' AS content, 6919 AS delay_minutes, 178 AS views
    UNION ALL SELECT 500 AS race, '발끝시선' AS nickname, '무등산 사진이 온통 바닥' AS title, '가슴에 달아 둔 카메라 각도를 너무 내렸네요. 세 시간짜리 등산화 리뷰가 됐습니다.' AS content, 2702 AS delay_minutes, 60 AS views
    -- 대회 299 · 후기 2개
    UNION ALL SELECT 299 AS race, '두류동아빠' AS nickname, '4km 중 제일 빠른 건' AS title, '야외음악당에서 사진 찍자니까 도망가는 둘째였습니다. 다 뛰고도 놀 힘이 남았다니 부럽네요.' AS content, 11121 AS delay_minutes, 3 AS views
    UNION ALL SELECT 299 AS race, '노란우산' AS nickname, '아이 눈높이에서 본 대회' AS title, '손잡고 출발했는데 나중엔 옆 친구랑 나란히 가더라고요. 뒤에서 둘이 얘기하며 걷는 모습만 찍어 왔습니다.' AS content, 6938 AS delay_minutes, 44 AS views
    -- 대회 310 · 후기 4개
    UNION ALL SELECT 310 AS race, '침산동참새' AS nickname, '노원체육공원 잔디 옆에서' AS title, '몸 풀 공간 찾느라 조금 헤맸어요. 10키로 출발 전에 친구랑 가볍게 한 바퀴 돈 게 큰 도움 됐네요.' AS content, 7075 AS delay_minutes, 85 AS views
    UNION ALL SELECT 310 AS race, '오분삼십초' AS nickname, '양말 짝짝이로 개인 최고' AS title, '대구 5km 출발 직전에 발견했습니다. 사진엔 티 나지만 기록이 좋아서 당분간 이렇게 신을까 봐요.' AS content, 2017 AS delay_minutes, 126 AS views
    UNION ALL SELECT 310 AS race, '풋살말고런' AS nickname, '노원체육공원 가는 길' AS title, '아침에 축구하러 가시는 분들 따라가니 바로 찾았어요. 운동복 입은 사람은 전부 대회 나가는 줄.' AS content, 9110 AS delay_minutes, 121 AS views
    UNION ALL SELECT 310 AS race, '막내의반란' AS nickname, '대구 10km에 동생 입문' AS title, '마지막엔 동생이 저보고 먼저 가라더니 골인 직전 저를 제쳤어요. 아직도 억울함.' AS content, 4893 AS delay_minutes, 182 AS views
    -- 대회 335 · 후기 6개
    UNION ALL SELECT 335 AS race, '마일리지제로' AS nickname, '더레이스 대구 복귀전' AS title, '두 달 쉬고 나간 첫 10K입니다. 반쯤 가니 숨보다 다리가 먼저 무거워져서 마지막엔 살살 뛰었습니다.' AS content, 10794 AS delay_minutes, 3 AS views
    UNION ALL SELECT 335 AS race, '현진입니다' AS nickname, '자매끼리 10키로' AS title, '먼저 들어가면 커피 사기로 했는데 동생이 진심으로 뛰더군요. 졌지만 비싼 걸로 얻어먹었어요.' AS content, 6611 AS delay_minutes, 44 AS views
    UNION ALL SELECT 335 AS race, '둘씩다섯' AS nickname, '10키로를 다섯 번으로' AS title, '2km씩 다섯 구간이라고 쪼개 생각하니 버틸 만했습니다. 마지막 한 구간은 생각할 정신도 없었지만요.' AS content, 676 AS delay_minutes, 64 AS views
    UNION ALL SELECT 335 AS race, '단체사진담당' AS nickname, '대구 원정의 수확' AS title, '동호회 유니폼 맞추고 처음 같이 뛰었습니다. 스타트 전에 열두 명 모인 사진 한 장으로 회비 뽑았어요.' AS content, 7979 AS delay_minutes, 125 AS views
    UNION ALL SELECT 335 AS race, '배터리3퍼' AS nickname, '손목시계 대신 친구' AS title, '시계 충전을 깜빡했는데 친구가 매번 시간 알려 줬습니다. 끝나고 배터리 좀 충전하고 살라고 잔소리 들었어요.' AS content, 3762 AS delay_minutes, 7 AS views
    UNION ALL SELECT 335 AS race, '십키로의맛' AS nickname, '일요일엔 늦잠파였는데' AS title, '요즘은 주말마다 대회 검색하네요. 대구 더레이스에서 10km 끊고 나니 다음 기록이 궁금해져요.' AS content, 11065 AS delay_minutes, 68 AS views
    -- 대회 445 · 후기 7개
    UNION ALL SELECT 445 AS race, '달서구민' AS nickname, '호림강나루에서 만난 옛 동료' AS title, '이직하고 삼 년 만에 만난 대리님이랑 출발 전까지 수다 떨었습니다. 후반에 다시 만나 같이 들어온 게 제일 신기해요.' AS content, 11068 AS delay_minutes, 85 AS views
    UNION ALL SELECT 445 AS race, '가을전어' AS nickname, '달서에서 하프 첫 완주' AS title, '마지막 1키로쯤 눈앞에 있는 분만 따라가자 했어요. 끝나고 감사하다고 하고 싶었는데 사람들 속에 사라지셨네요.' AS content, 6885 AS delay_minutes, 126 AS views
    UNION ALL SELECT 445 AS race, '성서공단' AS nickname, '달서에서 만난 페이스 친구' AS title, '말 걸 힘은 없어서 손짓으로만 앞뒤 바꿔 가며 달렸습니다. 마지막에 둘 다 웃으며 들어와서 기분 좋네요.' AS content, 2702 AS delay_minutes, 3 AS views
    UNION ALL SELECT 445 AS race, '크레파스' AS nickname, '호림강나루에서 기다리던 딸' AS title, '딸이 스케치북에 아빠 이름을 너무 조그맣게 써 와서 집에 와서야 읽었습니다. 지금 책상 앞에 붙여 놨어요.' AS content, 6848 AS delay_minutes, 129 AS views
    UNION ALL SELECT 445 AS race, '가을햇빛' AS nickname, '달서 가을 아침' AS title, '출발할 땐 긴장해서 몰랐는데 몸 풀리고 나니 달리기 참 좋은 날이었네요. 오랜만에 선선한 바람 실컷 맞았습니다.' AS content, 2631 AS delay_minutes, 11 AS views
    UNION ALL SELECT 445 AS race, '무사귀환' AS nickname, '이번엔 안 쥐났어요' AS title, '작년 하프에서 막판에 다리가 굳어서 고생했어요. 달서에서는 조금씩 속도를 올렸더니 끝까지 편안했습니다.' AS content, 9934 AS delay_minutes, 72 AS views
    UNION ALL SELECT 445 AS race, '야근없는팀장' AS nickname, '직장 선배 따라 나간 날' AS title, '퇴근 때마다 같이 뛰자는 선배를 피해 다녔는데 이제 제가 먼저 메신저 보냅니다. 대회 효과가 크네요.' AS content, 4822 AS delay_minutes, 133 AS views
    -- 대회 469 · 후기 8개
    UNION ALL SELECT 469 AS race, '산격동두부' AS nickname, '금호강에서 엄마랑 5km' AS title, '산격야영장에 돗자리 챙겨 가길 잘했어요. 다 뛰고 둘이 앉아서 싸 온 김밥 먹는데 소풍 같았습니다.' AS content, 9164 AS delay_minutes, 44 AS views
    UNION ALL SELECT 469 AS race, '발바닥불남' AS nickname, '북구사랑 10K 후기' AS title, '강변에서 혼자 뛸 때보다 페이스가 20초 빨랐어요. 대신 돌아올 때는 계단 내려가기가 영 불편했네요.' AS content, 4981 AS delay_minutes, 85 AS views
    UNION ALL SELECT 469 AS race, '산격캠퍼' AS nickname, '산격야영장에서 만난 텐트들' AS title, '소풍 온 것 같은 분위기에 신나서 사진부터 찍었어요. 막상 10km 뛰고 나니 누울 자리부터 찾게 되네요.' AS content, 605 AS delay_minutes, 15 AS views
    UNION ALL SELECT 469 AS race, '자유시간중' AS nickname, '금호강 옆 혼자만의 시간' AS title, '아이 낳고 처음으로 혼자 아침을 통째로 썼습니다. 5키로가 짧게 느껴진 건 오늘이 처음이에요.' AS content, 7908 AS delay_minutes, 76 AS views
    UNION ALL SELECT 469 AS race, '슬로모션' AS nickname, '북구사랑 막판 200' AS title, '친구가 저 앞에서 카메라 들고 뛰어오길래 웃으며 들어갔는데 동영상이 슬로모션이었답니다. 볼살까지 출렁출렁.' AS content, 3691 AS delay_minutes, 137 AS views
    UNION ALL SELECT 469 AS race, '새보는사람' AS nickname, '금호강에 오리 있던데' AS title, '뛰다 새 구경 하느라 친구 놓쳤어요. 다 끝나고 보니 친구도 다른 데서 새 찍고 있었음.' AS content, 10994 AS delay_minutes, 19 AS views
    UNION ALL SELECT 469 AS race, '점심은내가' AS nickname, '북구에서 뛴 우리 부서' AS title, '점심 내기라 다들 진심이었어요. 부장님이 제일 빨라서 누가 계산할지 눈치 봤네요.' AS content, 6777 AS delay_minutes, 80 AS views
    UNION ALL SELECT 469 AS race, '이모네집' AS nickname, '대구 사는 이모 덕분에' AS title, '전날 이모네 자고 걸어서 대회장 갔습니다. 끝나고도 걸어가면 된다고 큰소리쳤다가 결국 마중 부탁드렸어요.' AS content, 2560 AS delay_minutes, 141 AS views
    -- 대회 284 · 후기 6개
    UNION ALL SELECT 284 AS race, '갑천오리' AS nickname, '세 하천만큼 긴 하프' AS title, '엑스포 시민광장에 도착하니 익숙한 얼굴이 여기저기 보여서 힘이 났습니다. 주말마다 갑천 뛰시는 분들 다 오신 듯.' AS content, 10878 AS delay_minutes, 126 AS views
    UNION ALL SELECT 284 AS race, '손잡고한걸음' AS nickname, '가족코스로 다녀왔어요' AS title, '아이가 제 배번호를 달아 주느라 옷에 구멍을 여럿 냈네요. 집에 와서도 자기가 또 달아 주겠답니다.' AS content, 6695 AS delay_minutes, 3 AS views
    UNION ALL SELECT 284 AS race, '오리발대신' AS nickname, '수영반 사람들과 갑천 나들이' AS title, '물속에선 제가 제일 빠른데 밖에선 꼴찌네요. 저 기다려 준다고 다들 고생 많았습니다.' AS content, 2512 AS delay_minutes, 44 AS views
    UNION ALL SELECT 284 AS race, '물한모금더' AS nickname, '3대하천 10K에 재도전' AS title, '작년에는 걷고 뛰고를 반복했는데 이번엔 물 마실 때 빼고 계속 달렸어요. 그걸로 충분한 하루.' AS content, 9863 AS delay_minutes, 23 AS views
    UNION ALL SELECT 284 AS race, '응원석일열' AS nickname, '엑스포 광장에서 헤어진 세 식구' AS title, '아빠는 하프 엄마는 10 저는 5. 혼자 기다리기 심심할까 봐 책 가져갔는데 응원하느라 한 장도 못 읽음.' AS content, 5646 AS delay_minutes, 84 AS views
    UNION ALL SELECT 284 AS race, '책한장' AS nickname, '가족코스 유니폼은 잠옷 색깔' AS title, '아이들이 골라서 다 같이 연보라색 입고 갔어요. 멀리서도 금방 눈에 들어와서 의외로 편했습니다.' AS content, 534 AS delay_minutes, 145 AS views
    -- 대회 287 · 후기 6개
    UNION ALL SELECT 287 AS race, '풀잎관찰자' AS nickname, '다다다런 중에 새 구경' AS title, '과학관 앞에서 만난 친구가 새 이름을 줄줄 알아서 5키로 내내 해설 들으며 뛰었어요. 러닝보다 탐조에 더 소질 있을지도.' AS content, 2649 AS delay_minutes, 85 AS views
    UNION ALL SELECT 287 AS race, '연구소막내' AS nickname, '실험실 단체 10km' AS title, '다들 운동 안 한다더니 저만 진심으로 안 했습니다. 월요일부터 점심시간 산책이라도 끼워 달라고 했어요.' AS content, 9986 AS delay_minutes, 126 AS views
    UNION ALL SELECT 287 AS race, '견학온어른' AS nickname, '과학관에 운동복 입고' AS title, '학생 때 견학 왔던 과학관에서 이제는 배번호 달고 있다니 시간 참 빠르네요.' AS content, 7837 AS delay_minutes, 27 AS views
    UNION ALL SELECT 287 AS race, '도감수집가' AS nickname, '생물다양성이라는 말' AS title, '대회 이름이 어려워서 애한테 설명해 주다 같이 도감 찾아봤습니다. 뛰고 난 뒤에도 얘깃거리가 남아서 좋아요.' AS content, 3620 AS delay_minutes, 88 AS views
    UNION ALL SELECT 287 AS race, '칠판글씨' AS nickname, '다다다런 10K 기록 공개' AS title, '1시간 3분입니다. 실험실 칠판에 적어 놨더니 누가 내년 목표 59분이라고 밑에 써 놨어요.' AS content, 10923 AS delay_minutes, 149 AS views
    UNION ALL SELECT 287 AS race, '초록연구원' AS nickname, '연구단지 주말 풍경' AS title, '출근할 땐 회색 건물만 보이더니 뛰면서 보니 나무가 참 많더라고요. 집에 가는 길도 일부러 돌아갔습니다.' AS content, 6706 AS delay_minutes, 31 AS views
    -- 대회 297 · 후기 9개
    UNION ALL SELECT 297 AS race, '밥심으로' AS nickname, '4km라 친구 설득 성공' AS title, '5는 싫다던 친구가 4라니까 왔어요. 시민광장에 돌아와서는 다음에 10도 가자네요. 증인 구합니다.' AS content, 7808 AS delay_minutes, 3 AS views
    UNION ALL SELECT 297 AS race, '유성온천' AS nickname, '식품안전 하프와 아침밥' AS title, '처음으로 아침에 밥 반 공기 먹고 출발했어요. 늘 16km 근처에서 오던 허기가 덜해서 마지막까지 집중했습니다.' AS content, 3625 AS delay_minutes, 44 AS views
    UNION ALL SELECT 297 AS race, '만보내기' AS nickname, '식품안전 4키로 후기' AS title, '초등 동창하고 만보 걷기 내기하다 여기까지 왔어요. 오늘은 둘 다 만 보 넘겨서 무승부입니다.' AS content, 2489 AS delay_minutes, 92 AS views
    UNION ALL SELECT 297 AS race, '초코바반쪽' AS nickname, '간식 주머니 비우기' AS title, '하프 뛰면서 먹으려고 챙긴 것들을 출발 전에 절반이나 먹었습니다. 긴장하면 뭐가 자꾸 당기네요.' AS content, 9792 AS delay_minutes, 153 AS views
    UNION ALL SELECT 297 AS race, '키재기' AS nickname, '광장 바닥에 그려진 우리 그림자' AS title, '아들이랑 손잡고 찍은 그림자 사진 하나 남겼어요. 몇 년 뒤에 누가 더 큰지 다시 찍어 보려고요.' AS content, 5575 AS delay_minutes, 35 AS views
    UNION ALL SELECT 297 AS race, '오늘부터하프' AS nickname, '대전 하프에서 처음 본 숫자' AS title, '시계에 21 찍힌 걸 보니 신기해서 달리면서 화면 사진까지 남겼습니다. 사진은 전부 흐릿하지만요.' AS content, 463 AS delay_minutes, 96 AS views
    UNION ALL SELECT 297 AS race, '졸업생A' AS nickname, '동아리에서 단체로 간 식품안전런' AS title, '과 행사처럼 신청했는데 졸업한 선배들까지 오셨어요. 달리고 나서 급 동문회 열린 게 재밌었습니다.' AS content, 7766 AS delay_minutes, 157 AS views
    UNION ALL SELECT 297 AS race, '열쇠소리' AS nickname, '반바지 주머니의 함정' AS title, '열 키로 내내 차 키가 허벅지를 때렸어요. 다음엔 지퍼 달린 허리 주머니로 갑니다.' AS content, 3549 AS delay_minutes, 39 AS views
    UNION ALL SELECT 297 AS race, '갈마동택시' AS nickname, '대전역까지는 택시로' AS title, '갈 때는 시민광장까지 버스로 잘 갔는데 완주 후엔 환승할 자신이 없었습니다. 셋이 나눠 내니 괜찮았어요.' AS content, 10852 AS delay_minutes, 100 AS views
    -- 대회 298 · 후기 9개
    UNION ALL SELECT 298 AS race, '벚꽃없는벚꽃한터' AS nickname, '벚꽃한터 집결 팁' AS title, '같은 장소라도 지도 앱마다 찍히는 위치가 조금 달랐어요. 친구한테 위치 공유하고 나니 금방 만났습니다.' AS content, 882 AS delay_minutes, 85 AS views
    UNION ALL SELECT 298 AS race, '분홍초시계' AS nickname, '대전 10K 반반 전략' AS title, '전반 30분 후반 28분. 앞에서 다들 지나갈 때 참는 게 제일 힘들었습니다.' AS content, 8219 AS delay_minutes, 126 AS views
    UNION ALL SELECT 298 AS race, '한터기록장' AS nickname, '벚꽃한터라는 이름 때문에' AS title, '벚꽃 시즌에 찍어 둔 예전 사진 찾아서 같은 자리에서 한 장 더 남겼습니다. 풍경이 완전 달라요.' AS content, 6635 AS delay_minutes, 161 AS views
    UNION ALL SELECT 298 AS race, '반만왔다' AS nickname, '첫 10K를 대전에서' AS title, '5km까진 별거 아니라고 생각했어요. 그걸 한 번 더 해야 한다는 사실을 깨닫기 전까지는요.' AS content, 2418 AS delay_minutes, 43 AS views
    UNION ALL SELECT 298 AS race, '영상감독님' AS nickname, '더레이스 비공식 사진사' AS title, '남편보다 제가 7분 일찍 들어와서 카메라 준비할 여유가 있었어요. 남편은 제가 뒤에 있는 줄 알고 계속 뒤만 보더군요.' AS content, 9721 AS delay_minutes, 104 AS views
    UNION ALL SELECT 298 AS race, '오십팔분대' AS nickname, '세 번 만에 드디어' AS title, '앞선 두 번 모두 60분 몇 초였는데 이번 대전에서 58분까지 줄였어요. 기분 좋아서 집까지 걸었습니다.' AS content, 5504 AS delay_minutes, 165 AS views
    UNION ALL SELECT 298 AS race, '양쪽매듭' AS nickname, '양쪽 신발끈 길이가 다르면' AS title, '괜히 신경 쓰이는 사람 저뿐인가요. 출발 직전에 다시 묶는데 옆 사람도 똑같이 하고 있어 웃었습니다.' AS content, 1287 AS delay_minutes, 47 AS views
    UNION ALL SELECT 298 AS race, '미역국한상' AS nickname, '대전 친구 집에서 합숙' AS title, '아침에 미역국 끓여 준 친구 어머니 감사합니다. 덕분에 든든하게 완주하고 왔어요.' AS content, 7695 AS delay_minutes, 108 AS views
    UNION ALL SELECT 298 AS race, '톡방무음' AS nickname, '달리는 동안 폰 알림' AS title, '워치에 단체방 메시지가 계속 떠서 급한 일인가 했더니 다들 어디서 점심 먹을지 정하고 있었네요.' AS content, 3478 AS delay_minutes, 169 AS views
    -- 대회 317 · 후기 2개
    UNION ALL SELECT 317 AS race, '한밭새싹' AS nickname, '걷다가 뛰다가 같이' AS title, '초등학생 조카가 뛰면 뛰고 걸으면 걸었어요. 엑스포 쪽에선 다리 아프다더니 집에 와서 또 축구하러 가네요.' AS content, 8356 AS delay_minutes, 3 AS views
    UNION ALL SELECT 317 AS race, '국수세그릇' AS nickname, '런앤워크 이름대로' AS title, '무리 없이 5km 다녀왔습니다. 같이 걷는 분들이 꽤 있어 혼자 신청했는데도 편했어요.' AS content, 4173 AS delay_minutes, 44 AS views
    -- 대회 272 · 후기 3개
    UNION ALL SELECT 272 AS race, '치킨무추가' AS nickname, '오븐런 옷 고르기 실패' AS title, '대저생태공원에 흰 양말 신고 갔다가 제대로 흙 묻혀 왔습니다. 5키로 뛰는 내내 친구가 치킨 얘기만 했어요.' AS content, 3435 AS delay_minutes, 85 AS views
    UNION ALL SELECT 272 AS race, '낙동강바람' AS nickname, '부산 5K 전력으로' AS title, '짧은 거리라 처음부터 밀었는데 끝에 가니 입에서 단내 나네요. 기다리던 동생이 얼굴 보고 물부터 줬어요.' AS content, 10772 AS delay_minutes, 126 AS views
    UNION ALL SELECT 272 AS race, '균형잡기' AS nickname, '대저에서 닭다리 포즈' AS title, '친구가 오븐런 왔으면 이건 해야 된다고 해서 다 같이 한쪽 다리 들고 찍었습니다. 균형 잡기가 더 어려웠어요.' AS content, 10781 AS delay_minutes, 51 AS views
    -- 대회 276 · 후기 4개
    UNION ALL SELECT 276 AS race, '구포계단' AS nickname, '신라대에서 시작한 24K' AS title, '대학 때 지각할까 봐 뛰던 곳을 돈 내고 다시 뛰다니요. 그때보다 배낭은 가벼운데 다리는 훨씬 무겁습니다.' AS content, 829 AS delay_minutes, 3 AS views
    UNION ALL SELECT 276 AS race, '파란배낭' AS nickname, '부산50K 중 12K 후기' AS title, '긴 거리 나간 팀원들 기다리면서 옷 갈아입고 밥도 먹고 왔습니다. 다음엔 저도 24까지 욕심내 봅니다.' AS content, 8166 AS delay_minutes, 44 AS views
    UNION ALL SELECT 276 AS race, '신라대산책' AS nickname, '부산에서 산을 처음 뛰었어요' AS title, '바다 보러 왔다가 신라대에서 출발하는 12K에 반했습니다. 흙길에서 보폭 맞추는 재미가 있네요.' AS content, 6564 AS delay_minutes, 112 AS views
    UNION ALL SELECT 276 AS race, '계단네칸' AS nickname, '37K 끝에 만난 계단' AS title, '집 올라가는 계단 네 칸이 오늘 제일 높은 산이었습니다. 배낭도 현관에 내려놓고 그대로 누웠어요.' AS content, 2347 AS delay_minutes, 173 AS views
    -- 대회 311 · 후기 6개
    UNION ALL SELECT 311 AS race, '북항산책' AS nickname, '야반도주라는 말이 딱' AS title, '퇴근하고 옷만 갈아입고 북항으로 튀었습니다. 불 켜진 건물들이 물에 비치는데 이 맛에 밤에 뛰나 봐요.' AS content, 8303 AS delay_minutes, 85 AS views
    UNION ALL SELECT 311 AS race, '필름한장' AS nickname, '야경은 눈으로만' AS title, '야간 10km 사진 욕심에 폰 들고 뛰었는데 다 흔들림. 그나마 친구가 출발 전에 찍어 준 한 장 건졌어요.' AS content, 4120 AS delay_minutes, 126 AS views
    UNION ALL SELECT 311 AS race, '야근은내일' AS nickname, '북항 조명에 반한 밤' AS title, '낮에 일하던 사무실 불빛이 저 멀리 보이더군요. 오늘만큼은 야근하는 동료들한테 조금 미안했습니다.' AS content, 9650 AS delay_minutes, 55 AS views
    UNION ALL SELECT 311 AS race, '검은콩넷' AS nickname, '야반도주 드레스코드' AS title, '넷이 검정으로 맞췄는데 사진에 사람이 잘 안 보여요. 다음 야간런은 무조건 밝은색!' AS content, 5433 AS delay_minutes, 116 AS views
    UNION ALL SELECT 311 AS race, '칼퇴성공' AS nickname, '퇴근 가방 들고 북항으로' AS title, '노트북은 회사에 두고 오길 잘했어요. 젖은 옷을 담을 봉지를 안 가져온 게 유일한 실수.' AS content, 1216 AS delay_minutes, 177 AS views
    UNION ALL SELECT 311 AS race, '저녁열시' AS nickname, '열 시만 되면 졸린 사람' AS title, '친수공원 바람 맞으며 10km 뛰고 나니 집에 와서 새벽까지 또렷했습니다. 다음 날 일정은 비워 두는 게 좋겠네요.' AS content, 8519 AS delay_minutes, 59 AS views
    -- 대회 380 · 후기 6개
    UNION ALL SELECT 380 AS race, '수영구토박이' AS nickname, '광안리 밤을 다 같이' AS title, '늘 보던 바다인데 주위에서 한꺼번에 환호하니 소름이 돋았습니다. 집에 가서도 한참 잠이 안 오더군요.' AS content, 6262 AS delay_minutes, 3 AS views
    UNION ALL SELECT 380 AS race, '소리없는발' AS nickname, '일반 그룹에서 뛰었어요' AS title, '친구랑 그룹이 갈려서 따로 뛰었습니다. 끝나고 광안리에서 만나자고만 했더니 찾는 데 이십 분 걸렸어요.' AS content, 2079 AS delay_minutes, 44 AS views
    UNION ALL SELECT 380 AS race, '광안대교너머' AS nickname, '부산 야간런은 처음' AS title, '출발 기다리다 보니 은근 오래 서 있더라고요. 일찍 와서 모래밭에서 한참 논 게 뒤늦게 다리에 왔습니다.' AS content, 9416 AS delay_minutes, 85 AS views
    UNION ALL SELECT 380 AS race, '퇴근후바다' AS nickname, '사진 한 장 부탁드렸는데' AS title, '뒤에 계신 분이 연사로 스무 장쯤 찍어 주셨어요. 광안리 야경 배경으로 드디어 마음에 드는 사진 생겼습니다.' AS content, 5233 AS delay_minutes, 126 AS views
    UNION ALL SELECT 380 AS race, '남천동식빵' AS nickname, '집 갈 때까지가 레이스' AS title, '다들 끝나는 시간이 비슷해서 택시가 잘 안 잡혔어요. 친구랑 수다 떨면서 조금 걸어 나갔습니다.' AS content, 1050 AS delay_minutes, 3 AS views
    UNION ALL SELECT 380 AS race, '토요일의파랑' AS nickname, '플러스 그룹 혼자 다녀옴' AS title, '혼자 가면 심심할까 봐 걱정했는데 바다 보고 음악 듣다 보니 어느새 출발이었어요. 다음에도 혼자 갈 만합니다.' AS content, 8387 AS delay_minutes, 44 AS views
    -- 대회 431 · 후기 2개
    UNION ALL SELECT 431 AS race, '다리일곱' AS nickname, '77이라는 숫자' AS title, '세븐 브릿지 신청할 때는 숫자가 재밌었는데 40 넘어가니까 하나도 안 웃깁니다. 마지막엔 1km씩만 세면서 갔어요.' AS content, 8524 AS delay_minutes, 85 AS views
    UNION ALL SELECT 431 AS race, '부산원정대' AS nickname, '긴 하루를 마치고' AS title, '다리 위에서 본 부산 풍경이 아직도 선해요. 장거리라 먹는 걸 조금씩 나눴는데 후반엔 단맛이 지겨워졌습니다.' AS content, 3466 AS delay_minutes, 126 AS views
    -- 대회 249 · 후기 9개
    UNION ALL SELECT 249 AS race, '마포감자' AS nickname, '평화광장 4km 걷기' AS title, '아빠가 무릎 때문에 걷기로 신청하셨는데 제가 못 따라갈 정도로 빠르시네요. 다음엔 저도 팔 좀 흔들면서 걸어야겠어요.' AS content, 2163 AS delay_minutes, 3 AS views
    UNION ALL SELECT 249 AS race, '성산동주민' AS nickname, '대한경제 10km 혼자 참가' AS title, '평화의공원은 워낙 넓어서 가방 맡기고 친구 만나기가 쉽지 않았어요. 결국 따로 뛰고 점심에 합류했습니다.' AS content, 9500 AS delay_minutes, 44 AS views
    UNION ALL SELECT 249 AS race, '초록신호' AS nickname, '공원 입구에서 길을 물었더니' AS title, '같은 대회 나오신 분이 평화광장까지 같이 가 주셨어요. 덕분에 늦지 않게 짐도 맡겼습니다.' AS content, 5317 AS delay_minutes, 85 AS views
    UNION ALL SELECT 249 AS race, '여섯시기상' AS nickname, '하프 목표는 두 시간 십 분' AS title, '첫 10을 너무 잘 뛰어서 은근 두 시간 기대했는데 역시 욕심이었네요. 2시간 8분으로 목표는 달성!' AS content, 1134 AS delay_minutes, 126 AS views
    UNION ALL SELECT 249 AS race, '고무줄페이스' AS nickname, '10K 구간 기록이 널뛰네요' AS title, '사람 몰릴 때마다 서두른 게 오히려 손해였어요. 다음엔 추월할 생각 말고 빈자리 생길 때까지 기다려 보려고요.' AS content, 8471 AS delay_minutes, 3 AS views
    UNION ALL SELECT 249 AS race, '상암동꽃집' AS nickname, '아침 장사 쉬고 다녀왔어요' AS title, '일요일에 가게 비우는 게 쉽진 않았지만 같이 일하는 동생이랑 걷기 코스로 좋은 추억 만들었습니다.' AS content, 3413 AS delay_minutes, 44 AS views
    UNION ALL SELECT 249 AS race, '걷기왕김씨' AS nickname, '4km도 기록 남겨 봤어요' AS title, '아내랑 매일 동네 돌던 게 전부였는데 배번호 달고 걸으니 자꾸 시계 보게 되네요. 집에 와서 둘이 기록 비교했습니다.' AS content, 10750 AS delay_minutes, 85 AS views
    UNION ALL SELECT 249 AS race, '왼발먼저' AS nickname, '평화의공원 벤치에서' AS title, '일행 올 때까지 잠깐 앉아 있다가 옆자리 분이랑 다음 대회 정보 교환했어요. 좋은 코스 하나 알아 갑니다.' AS content, 6567 AS delay_minutes, 126 AS views
    UNION ALL SELECT 249 AS race, '고라니출몰' AS nickname, '주말 아침에 이런 활기가' AS title, '하프 응원하러 온 강아지가 지나가는 사람마다 꼬리를 흔들어 줘서 힘 빠질 때 한 번 웃었습니다.' AS content, 2384 AS delay_minutes, 3 AS views
    -- 대회 253 · 후기 9개
    UNION ALL SELECT 253 AS race, '광화문출근러' AS nickname, '출근길을 운동화로' AS title, '늘 버스 창문으로 보던 광화문을 도로 한가운데서 보니 기분이 묘했습니다. 첫 하프라 긴장했는데 그 순간 싹 풀렸어요.' AS content, 3961 AS delay_minutes, 44 AS views
    UNION ALL SELECT 253 AS race, '매일한강' AS nickname, '서하마 10K 짧은 후기' AS title, '시계 켜는 걸 잊고 뛰다 1키로쯤 뒤늦게 시작했습니다. 기록 앱엔 9키로밖에 없지만 제 마음속엔 완주입니다.' AS content, 11298 AS delay_minutes, 85 AS views
    UNION ALL SELECT 253 AS race, '회사앞횡단보도' AS nickname, '광화문역부터 긴장' AS title, '개찰구 나가자마자 러닝복 천지라 그때부터 실감 났어요. 긴장하면 배 아픈 편이라 일찍 오길 잘했습니다.' AS content, 6240 AS delay_minutes, 126 AS views
    UNION ALL SELECT 253 AS race, '서촌막내' AS nickname, '출발 전 화장실 시간' AS title, '친구 기다리다 같이 줄 섰더니 준비운동할 시간이 부족했어요. 먼저 볼일 보고 만나는 걸 추천합니다.' AS content, 2057 AS delay_minutes, 3 AS views
    UNION ALL SELECT 253 AS race, '하프너머' AS nickname, '두 번째 서하마' AS title, '작년에는 앞만 보고 달렸는데 이번엔 고개 들고 서울 구경도 꽤 했습니다. 기록은 오히려 2분 단축됐어요.' AS content, 9394 AS delay_minutes, 44 AS views
    UNION ALL SELECT 253 AS race, '종이컵한모금' AS nickname, '급수 받을 때' AS title, '첫 테이블에 사람이 몰려서 살짝 지나쳐 받았습니다. 선 채로 한 모금 마시고 가니 옷 안 젖고 좋네요.' AS content, 5211 AS delay_minutes, 85 AS views
    UNION ALL SELECT 253 AS race, '안국역세권' AS nickname, '우리 동네가 출발지' AS title, '집에서 걸어나가서 출발하는 기분 최고. 문제는 끝나고 집에 오는 게 생각보다 멀었다는 점입니다.' AS content, 1028 AS delay_minutes, 126 AS views
    UNION ALL SELECT 253 AS race, '덕수궁돌담' AS nickname, '시계랑 건물 사이' AS title, '도심만 들어가면 순간 페이스가 자꾸 튀어서 그냥 1km마다 시간만 봤어요. 덕분에 덜 조급해졌습니다.' AS content, 8365 AS delay_minutes, 3 AS views
    UNION ALL SELECT 253 AS race, '손가락사진' AS nickname, '광화문 한가운데에서' AS title, '사진 찍겠다고 팔을 들었는데 화면에 제 손가락만 크게 나왔습니다. 다시 보러 내년에도 신청해야겠어요.' AS content, 3407 AS delay_minutes, 120 AS views
    -- 대회 260 · 후기 10개
    UNION ALL SELECT 260 AS race, '언니따라' AS nickname, '여성마라톤 세 자매 출동' AS title, '막내는 3, 둘째는 5, 저는 10 뛰었습니다. 평화광장에 도착했더니 둘이 벌써 간식 다 먹고 있더군요.' AS content, 2742 AS delay_minutes, 44 AS views
    UNION ALL SELECT 260 AS race, '망원빵순이' AS nickname, '엄마가 먼저 신청한 5km' AS title, '딸이랑 같이 뛰는 게 소원이라고 하셔서 갔는데 제가 더 신났어요. 내년에도 같은 티 입고 사진 남기기로 했습니다.' AS content, 9204 AS delay_minutes, 85 AS views
    UNION ALL SELECT 260 AS race, '견주아님' AS nickname, '딸이랑 3km가 이렇게 길다니' AS title, '평화광장에서 만나는 강아지마다 인사하느라 한참 걸렸어요. 딸은 오늘이 세상에서 제일 좋았대요.' AS content, 10710 AS delay_minutes, 181 AS views
    UNION ALL SELECT 260 AS race, '여유한스푼' AS nickname, '10km 신청한 나 칭찬해' AS title, '처음엔 5로 바꾸고 싶었는데 끝나고 보니 조금 더 뛰어도 되겠더라고요. 하프 생각이 솔솔 납니다.' AS content, 6493 AS delay_minutes, 63 AS views
    UNION ALL SELECT 260 AS race, '대화의발견' AS nickname, '엄마 모임 첫 외출' AS title, '아이들 없이 넷이 모인 게 처음이에요. 여성마라톤 끝나고 점심 먹으면서 다음 달 일정까지 잡았습니다.' AS content, 2276 AS delay_minutes, 124 AS views
    UNION ALL SELECT 260 AS race, '첫발디딤' AS nickname, '3km에서 시작한 운동' AS title, '작년엔 친구 응원만 했어요. 올해는 제 이름으로 신청해서 출발선에 섰다는 것만으로도 기분이 묘했습니다.' AS content, 9579 AS delay_minutes, 6 AS views
    UNION ALL SELECT 260 AS race, '셀카삼각대' AS nickname, '평화광장에서 셀프 타이머' AS title, '휴대폰 세워 놓고 열 번은 왔다 갔다 했습니다. 달리기보다 사진에 진심인 우리 반 친구들.' AS content, 5362 AS delay_minutes, 67 AS views
    UNION ALL SELECT 260 AS race, '왕리본' AS nickname, '분홍 리본 덕분에' AS title, '엄마가 가방에 리본을 크게 달아 주셨는데 짐 찾을 때 한눈에 보였어요. 왜 그리 큰 걸 달았나 했더니.' AS content, 1145 AS delay_minutes, 128 AS views
    UNION ALL SELECT 260 AS race, '페이스친구' AS nickname, '여성마라톤 5km 친구 페이서' AS title, '늘 저 혼자 기록 욕심냈는데 오늘은 옆에서 시간만 불러 줬어요. 친구가 해냈다고 웃는 게 더 좋았습니다.' AS content, 8448 AS delay_minutes, 10 AS views
    UNION ALL SELECT 260 AS race, '산책앱' AS nickname, '친정엄마의 첫 운동 앱' AS title, '기록 저장하는 법 알려 드렸더니 집에 오자마자 동네 한 바퀴 또 돌고 인증 보내셨어요. 체력은 저보다 좋으시네요.' AS content, 4231 AS delay_minutes, 71 AS views
    -- 대회 268 · 후기 5개
    UNION ALL SELECT 268 AS race, '연두색끈' AS nickname, '문화비축기지에서 두근두근' AS title, '하트시그널이라고 친구가 소개팅 하냐고 놀렸는데 심장이 제일 빨리 뛴 건 마지막 500m였습니다.' AS content, 5021 AS delay_minutes, 126 AS views
    UNION ALL SELECT 268 AS race, '혼자서도잘해' AS nickname, '10km 끝나고 한 바퀴 더' AS title, '뛰면서는 주변을 못 봐서 끝나고 문화비축기지를 천천히 걸었어요. 사진 좋아하시는 분들은 시간 좀 남겨 가세요.' AS content, 838 AS delay_minutes, 3 AS views
    UNION ALL SELECT 268 AS race, '기지탐험' AS nickname, '탱크 앞에서 길 찾기' AS title, '문화비축기지에서 탱크 앞이라고만 하면 안 됩니다. 각자 다른 데 서 있다 통화하고 알았어요.' AS content, 10639 AS delay_minutes, 132 AS views
    UNION ALL SELECT 268 AS race, '반쪽하트' AS nickname, '하트시그널 손하트 실패' AS title, '친구랑 골인할 때 큰 하트 만들기로 했는데 저는 오른쪽 친구도 오른쪽. 사진에 반쪽 하트 두 개 남았어요.' AS content, 6422 AS delay_minutes, 14 AS views
    UNION ALL SELECT 268 AS race, '세번째데이트' AS nickname, '10K도 데이트가 되네요' AS title, '소개받은 분이랑 세 번째 만남이 대회였습니다. 대화는 거의 못 했지만 다음에 같이 뛸 약속은 잡았어요.' AS content, 2205 AS delay_minutes, 75 AS views
    -- 대회 275 · 후기 5개
    UNION ALL SELECT 275 AS race, '영수는아님' AS nickname, '여의도에서 진짜 혼자 뜀' AS title, '같이 신청한 형이 늦잠 자서 대회 이름대로 나 홀로 10km. 점심은 형한테 얻어먹었습니다.' AS content, 6735 AS delay_minutes, 44 AS views
    UNION ALL SELECT 275 AS race, '러닝은직진' AS nickname, '여의도공원에서 별명으로' AS title, '러닝 모임 사람들 닉네임만 알아서 문화의마당에서 큰 소리로 부르는데 좀 민망했어요. 그래도 한 번에 찾음.' AS content, 2552 AS delay_minutes, 85 AS views
    UNION ALL SELECT 275 AS race, '같은신발' AS nickname, '솔로런에 커플 운동화' AS title, '여의도에서 처음 만난 분이랑 신발이 색까지 같았습니다. 사이즈도 비슷해서 서로 신발 얘기만 한참 했네요.' AS content, 9508 AS delay_minutes, 136 AS views
    UNION ALL SELECT 275 AS race, '여의도솔로' AS nickname, '문화의마당 뒷줄에서' AS title, '혼자 온 사람이 저밖에 없을 줄 알았는데 같이 사진 찍어 주다 금방 친해졌어요. 여의도에 달리기 친구 생겼습니다.' AS content, 5291 AS delay_minutes, 18 AS views
    UNION ALL SELECT 275 AS race, '직진만세' AS nickname, '나는 솔로 기록도 솔로' AS title, '10km 내내 아는 얼굴이 안 보여서 온전히 혼자 뛰었어요. 끝나고 보니 일행이 저보다 한참 뒤에 있었음.' AS content, 1074 AS delay_minutes, 79 AS views
    -- 대회 396 · 후기 6개
    UNION ALL SELECT 396 AS race, '금강수달' AS nickname, '마루공원 아래서 10K' AS title, '금강변 자전거로 지나다닐 때는 짧아 보였는데 뛰어 보니 한참이네요. 돌아올 때 바람이 얼굴로 와서 꽤 힘들었어요.' AS content, 11329 AS delay_minutes, 126 AS views
    UNION ALL SELECT 396 AS race, '조치원복숭아' AS nickname, '첫 5km에 엄마 초대' AS title, '어디 서 계실지 몰라서 지나가는 분들 얼굴만 보고 뛰었어요. 엄마는 제가 못 보고 간 줄 알고 계속 손 흔드셨대요.' AS content, 6271 AS delay_minutes, 3 AS views
    UNION ALL SELECT 396 AS race, '입다물자' AS nickname, '물가에선 벌레 조심' AS title, '금강변에서 입 벌리고 뛰다 작은 날벌레랑 정면충돌했습니다. 뒤에 친구가 웃다가 똑같이 당함.' AS content, 8377 AS delay_minutes, 140 AS views
    UNION ALL SELECT 396 AS race, '강물사진' AS nickname, '세종 출근 전 연습하던 곳' AS title, '늘 혼자 찍던 금강 사진에 오늘은 사람들이 빼곡하네요. 자주 뛰던 길이라 덜 긴장했습니다.' AS content, 4160 AS delay_minutes, 22 AS views
    UNION ALL SELECT 396 AS race, '꼬마운동화' AS nickname, '마루공원까지 걸어 내려가며' AS title, '아이가 제 운동화랑 똑같은 걸 신었다며 발만 모아 사진 찍자더군요. 그 사진이 오늘 제일 마음에 들어요.' AS content, 10568 AS delay_minutes, 83 AS views
    UNION ALL SELECT 396 AS race, '앞사람따라' AS nickname, '저스트런 5키로 끝' AS title, '앞에 세 분이 일정하게 가셔서 졸졸 따라갔어요. 덕분에 처음부터 끝까지 한 번도 안 쉬었습니다.' AS content, 6351 AS delay_minutes, 144 AS views
    -- 대회 452 · 후기 8개
    UNION ALL SELECT 452 AS race, '한글사랑' AS nickname, '10.9라는 거리' AS title, '10에서 버릇처럼 시계 끌 뻔했습니다. 한글날 생각하면서 남은 900미터 더 뛰었어요. 거리 정한 분 센스 좋네요.' AS content, 2088 AS delay_minutes, 44 AS views
    UNION ALL SELECT 452 AS race, '가온누리' AS nickname, '5.15 완주했습니다' AS title, '세종중앙공원에서 아이가 왜 5.15냐고 묻길래 같이 찾아봤습니다. 집에 와서 배번호 뒤에 자기 이름도 한글로 크게 적어 놨네요.' AS content, 9425 AS delay_minutes, 85 AS views
    UNION ALL SELECT 452 AS race, '한글날생일' AS nickname, '생일 기념 한글런' AS title, '생일이 거리랑 같아서 꼭 뛰어 보고 싶었어요. 오늘 운동 기록은 별표 찍어서 저장했습니다.' AS content, 5242 AS delay_minutes, 126 AS views
    UNION ALL SELECT 452 AS race, '나랏말싸미' AS nickname, '남은 150m의 힘' AS title, '5km 개인 기록 깨고 좋아하다가 아직 안 끝난 걸 깨달았어요. 마지막에 표정 관리가 안 됐네요.' AS content, 1059 AS delay_minutes, 3 AS views
    UNION ALL SELECT 452 AS race, '세종책벌레' AS nickname, '가족끼리 한글 이름으로' AS title, '순우리말 이름 가진 조카랑 같이 걸었습니다. 다른 분들 등에 적힌 글자 읽어 가며 심심할 틈이 없었어요.' AS content, 8396 AS delay_minutes, 44 AS views
    UNION ALL SELECT 452 AS race, '먹물한방울' AS nickname, '이름 석 자를 크게' AS title, '한글런이라 배번호 옆에 제 이름을 붓펜으로 써 붙였습니다. 지나가다 이름 불러 주신 분들 덕에 힘 났어요.' AS content, 2134 AS delay_minutes, 26 AS views
    UNION ALL SELECT 452 AS race, '시월아홉' AS nickname, '10월 9일에 10.9' AS title, '운동 기록을 10.90에 딱 맞추고 싶었는데 정작 시계 멈추는 걸 깜빡했네요. 집 가는 길까지 저장됐어요.' AS content, 9437 AS delay_minutes, 87 AS views
    UNION ALL SELECT 452 AS race, '활자중독' AS nickname, '책 모임에서 달리기 모임으로' AS title, '한글 관련 책 한 권 읽고 다 같이 참가했어요. 5.15코스 걷는 동안 독서 토론도 마쳤습니다.' AS content, 5220 AS delay_minutes, 148 AS views
    -- 대회 466 · 후기 8개
    UNION ALL SELECT 466 AS race, '불꽃양말' AS nickname, '11.9km의 의미' AS title, '평소 10에서 멈추던 저한테 남은 1.9km가 길게 느껴졌어요. 메모리얼런 취지를 떠올리며 걸음을 이어 갔습니다.' AS content, 1333 AS delay_minutes, 85 AS views
    UNION ALL SELECT 466 AS race, '나성동하루' AS nickname, '동료들과 5km' AS title, '교대 때문에 같이 운동할 일이 드문데 이번엔 넷이 시간을 맞췄습니다. 중앙공원에서 찍은 단체사진 바로 인화했어요.' AS content, 7795 AS delay_minutes, 126 AS views
    UNION ALL SELECT 466 AS race, '주황편지' AS nickname, '소방관 형 생각하며' AS title, '교대라 못 온 형 대신 사진 많이 남겨 왔어요. 완주하자마자 영상 통화해서 세종중앙공원 분위기 보여 줬습니다.' AS content, 1003 AS delay_minutes, 30 AS views
    UNION ALL SELECT 466 AS race, '천천한걸음' AS nickname, '기억에 남을 119' AS title, '옷에 작은 주황 리본을 달고 친구 셋이 같은 속도로 갔습니다. 기록 안 보고 달린 건 정말 오랜만이네요.' AS content, 8306 AS delay_minutes, 91 AS views
    UNION ALL SELECT 466 AS race, '열두번째키로' AS nickname, '11.9 끝에 100m 더' AS title, '운동 앱에 12를 채우고 싶어서 한쪽으로 나와 조금 더 천천히 뛰었습니다. 동료들이 참 유난이라고 웃네요.' AS content, 4089 AS delay_minutes, 152 AS views
    UNION ALL SELECT 466 AS race, '가만한빛' AS nickname, '중앙공원에 혼자 서서' AS title, '메모리얼런이라는 이름을 다시 한번 생각하게 됐습니다. 다음번에는 저희 팀원들과 같이 오려고요.' AS content, 11392 AS delay_minutes, 34 AS views
    UNION ALL SELECT 466 AS race, '물음표네' AS nickname, '어른 둘 초등 둘' AS title, '5km를 아이들과 걸으며 소방서에서 어떤 일을 하는지 얘기했어요. 집에 가서도 물음표가 끊이질 않네요.' AS content, 6280 AS delay_minutes, 95 AS views
    UNION ALL SELECT 466 AS race, '라디오꺼짐' AS nickname, '올해 제일 조용한 출발 준비' AS title, '평소엔 음악부터 트는데 오늘은 일행이랑 말없이 신발끈만 묶었습니다. 오래 기억하고 싶은 아침입니다.' AS content, 2063 AS delay_minutes, 156 AS views
    -- 대회 471 · 후기 7개
    UNION ALL SELECT 471 AS race, '회의는짧게' AS nickname, '런26 동료들과 참가' AS title, '회의실에서만 보던 분들을 반바지 차림으로 중앙공원에서 만나니 어색하더라고요. 5키로 지나니 존댓말 할 숨도 없었음.' AS content, 10812 AS delay_minutes, 3 AS views
    UNION ALL SELECT 471 AS race, '대평동라라' AS nickname, '세종 5km 조용히 완주' AS title, '사람 많은 거 부담돼서 한참 뒤에서 갔습니다. 공원 산책할 때랑 비슷한 느낌이라 다음에는 10도 괜찮겠다 싶어요.' AS content, 6629 AS delay_minutes, 44 AS views
    UNION ALL SELECT 471 AS race, '칼퇴주무관' AS nickname, '부서 막내의 야심' AS title, '공무원 10km 신청하고 과장님은 이겨 보겠다고 큰소리쳤는데 오늘부터 존경하기로 했습니다.' AS content, 9366 AS delay_minutes, 38 AS views
    UNION ALL SELECT 471 AS race, '프로필김씨' AS nickname, '런26에서 실물 영접' AS title, '평소 메신저 프로필로만 보던 다른 지사 분들을 중앙공원에서 만났어요. 얼굴보다 목소리가 더 익숙했습니다.' AS content, 5149 AS delay_minutes, 99 AS views
    UNION ALL SELECT 471 AS race, '일하는세친구' AS nickname, '세종 5km 워킹맘 셋' AS title, '하루 전까지 누가 아이 맡길 수 있나 톡이 바빴는데 결국 전원 참석했습니다. 그게 오늘의 최고 성과예요.' AS content, 932 AS delay_minutes, 160 AS views
    UNION ALL SELECT 471 AS race, '사번대신' AS nickname, '명찰 대신 배번호' AS title, '같이 일할 땐 몰랐던 동료의 승부욕을 봤어요. 마지막 직선에서 자세부터 달라지던데요.' AS content, 8235 AS delay_minutes, 42 AS views
    UNION ALL SELECT 471 AS race, '공원투표' AS nickname, '달린 뒤 돗자리 회의' AS title, '다음에는 어느 대회 나갈지 중앙공원 잔디 옆에서 투표했습니다. 회사 회의도 이렇게 빨리 끝났으면.' AS content, 4018 AS delay_minutes, 103 AS views
    -- 대회 501 · 후기 2개
    UNION ALL SELECT 501 AS race, '조치원역' AS nickname, '시민운동장 트랙이 반가웠어요' AS title, '전국대회라는 말에 살짝 겁먹었는데 저처럼 천천히 가는 분들도 많더군요. 10km 내내 덜 외로웠습니다.' AS content, 11086 AS delay_minutes, 85 AS views
    UNION ALL SELECT 501 AS race, '달려라민재' AS nickname, '학생부 5K 엄마 후기' AS title, '아들이 운동장 들어오기 전에 영상 찍을 준비 다 해놨는데 카메라가 제 얼굴 쪽이었어요. 아들한테 한 달 놀림감 생겼네요.' AS content, 6903 AS delay_minutes, 126 AS views
    -- 대회 323 · 후기 10개
    UNION ALL SELECT 323 AS race, '태화강왜가리' AS nickname, '고래 마라톤 첫 하프' AS title, '태화강 둔치에서 연습한 보람이 있네요. 익숙한 길 보일 때마다 마음이 편해져서 마지막까지 크게 안 처졌어요.' AS content, 11360 AS delay_minutes, 3 AS views
    UNION ALL SELECT 323 AS race, '울산큰애기' AS nickname, '10km 뛰고 국밥' AS title, '멀리서 온 동생 데리고 고래 마라톤 다녀왔습니다. 뛰는 내내 조용하더니 국밥집에서 갑자기 말이 많아지네요.' AS content, 6302 AS delay_minutes, 44 AS views
    UNION ALL SELECT 323 AS race, '삼산동감자' AS nickname, '둔치에 돗자리 깔고' AS title, '5키로 마치고 하프 나간 형 기다리며 태화강 구경했어요. 혼자 앉아 있기 뭐해서 들어오는 분들 박수 쳐 드렸습니다.' AS content, 2119 AS delay_minutes, 85 AS views
    UNION ALL SELECT 323 AS race, '고래열마리' AS nickname, '고래 그림 그린 모자' AS title, '아이한테 흰 모자 꾸며 달랬더니 고래를 열 마리는 그려 놨습니다. 태화강에서 제일 잘 보였대요.' AS content, 11321 AS delay_minutes, 164 AS views
    UNION ALL SELECT 323 AS race, '하나둘열' AS nickname, '강변 따라 열 걸음씩' AS title, '지칠 때마다 열 걸음만 더 뛰자 했더니 어느새 10키로 끝. 숫자 세는 데 은근 재능 있네요.' AS content, 7104 AS delay_minutes, 46 AS views
    UNION ALL SELECT 323 AS race, '반가운이름' AS nickname, '둔치에서 다시 만난 친구' AS title, '예전 회사 달리기 모임 멤버랑 우연히 만났어요. 둘 다 사는 곳은 바뀌었는데 뛰는 건 여전하네요.' AS content, 1992 AS delay_minutes, 107 AS views
    UNION ALL SELECT 323 AS race, '주말장거리' AS nickname, '울산에서 두 번째 하프' AS title, '첫 대회 때는 중간에 멈춰 종아리만 주물렀는데 이번엔 무사통과. 주말 긴 거리 연습이 드디어 빛을 봅니다.' AS content, 9295 AS delay_minutes, 168 AS views
    UNION ALL SELECT 323 AS race, '물고기박사' AS nickname, '고래 찾는 꼬마들' AS title, '이름 듣고 진짜 고래 보러 가는 줄 알았던 조카 둘 설득하느라 애먹었습니다. 태화강 물고기로 겨우 합의.' AS content, 5078 AS delay_minutes, 50 AS views
    UNION ALL SELECT 323 AS race, '재생목록' AS nickname, '딱 한 곡 차이' AS title, '5km 재생목록 마지막 곡 시작할 때 들어오려고 했는데 한 곡을 더 들었어요. 다음엔 노래를 긴 걸로 바꿔야지.' AS content, 861 AS delay_minutes, 111 AS views
    UNION ALL SELECT 323 AS race, '한바퀴추가' AS nickname, '하프 마치고 둔치 한 바퀴' AS title, '바로 차 타면 다리 뻣뻣해질까 봐 조금 걸었어요. 그제야 강 건너 풍경이 눈에 들어오네요.' AS content, 8164 AS delay_minutes, 172 AS views
    -- 대회 385 · 후기 7개
    UNION ALL SELECT 385 AS race, '산길만보면' AS nickname, '청운산장 앞에서 긴장 백배' AS title, '43K 신청하고 로드 풀보다 조금 더 가면 되겠지 했던 저를 말리고 싶습니다. 오르막에서 시계가 멈춘 줄 알았어요.' AS content, 6576 AS delay_minutes, 126 AS views
    UNION ALL SELECT 385 AS race, '능선위의점' AS nickname, '85K 도중에 접었습니다' AS title, '발바닥이 계속 쓸려서 더 가기 어렵겠더군요. 영남알프스 경치가 좋아 더 아쉬웠지만 집에 무사히 온 걸로 됐습니다.' AS content, 2393 AS delay_minutes, 3 AS views
    UNION ALL SELECT 385 AS race, '스틱한쌍' AS nickname, '청운산장 가기 전 긴장' AS title, '짐을 세 번이나 다시 쌌어요. 그래도 출발하고 나니 스틱 고무마개를 집에 두고 온 게 떠오르더라고요.' AS content, 3947 AS delay_minutes, 54 AS views
    UNION ALL SELECT 385 AS race, '팔백미터' AS nickname, '영알 43K의 시간 감각' AS title, '열심히 올라서 시계 봤는데 800미터. 내려와서 시계 봐도 800미터. 산에서는 거리가 다르게 흐르네요.' AS content, 11250 AS delay_minutes, 115 AS views
    UNION ALL SELECT 385 AS race, '쉬어가는산' AS nickname, '바위 앞에선 잠시 대기' AS title, '앞사람 지나갈 때 숨도 돌리고 경치도 봤습니다. 평지에서는 그렇게 조급하던 제가 여기선 느긋해졌어요.' AS content, 7033 AS delay_minutes, 176 AS views
    UNION ALL SELECT 385 AS race, '오르막언니' AS nickname, '등산 친구가 달리기를 시작한 날' AS title, '평소 같이 걷던 언니랑 43 다녀왔어요. 올라갈 땐 언니가 내려올 땐 제가 앞장섰습니다.' AS content, 1921 AS delay_minutes, 58 AS views
    UNION ALL SELECT 385 AS race, '검은사진' AS nickname, '85 사진 정리하다가' AS title, '처음 스무 장은 풍경이고 나머지는 배낭 안에서 눌린 새까만 사진이네요. 고생한 만큼 더 남겨 둘걸.' AS content, 9224 AS delay_minutes, 119 AS views
    -- 대회 483 · 후기 8개
    UNION ALL SELECT 483 AS race, '간월재바람' AS nickname, '2피크도 충분하네요' AS title, '웰컴센터에서 출발할 땐 가벼웠는데 두 번째 오를 때는 말이 안 나오더라고요. 내년 목표도 일단 2피크입니다.' AS content, 1090 AS delay_minutes, 44 AS views
    UNION ALL SELECT 483 AS race, '등고선덕후' AS nickname, '울주 5피크 가방 정리 팁' AS title, '자주 먹는 걸 뒤에 넣어 놔서 매번 가방을 내렸어요. 앞주머니 잘 쓰는 분들 보면서 하나 배웠습니다.' AS content, 8427 AS delay_minutes, 85 AS views
    UNION ALL SELECT 483 AS race, '일곱고개' AS nickname, '나인피크 7피크 후기' AS title, '한 봉우리 넘을 때마다 머릿속으로 체크했습니다. 마지막엔 이름보다 숫자로 기억하고 있더라고요.' AS content, 5007 AS delay_minutes, 180 AS views
    UNION ALL SELECT 483 AS race, '영남산길' AS nickname, '울주에서 첫 2피크' AS title, '복합웰컴센터에 도착하자마자 화려한 장비 보고 기가 죽었는데 막상 산에 오르니 익숙한 산 냄새에 안심됐어요.' AS content, 790 AS delay_minutes, 62 AS views
    UNION ALL SELECT 483 AS race, '바람한겹' AS nickname, '바람막이 한 장의 무게' AS title, '오를 때는 왜 넣었나 싶다가 능선에서 꺼내 입자마자 챙긴 저를 칭찬했습니다.' AS content, 8093 AS delay_minutes, 123 AS views
    UNION ALL SELECT 483 AS race, '메아리만' AS nickname, '5피크 혼자 가도 되네요' AS title, '갈림길마다 멀리서 달려오는 발소리가 들려서 생각만큼 적적하지 않았어요. 혼잣말은 좀 늘었습니다.' AS content, 3876 AS delay_minutes, 5 AS views
    UNION ALL SELECT 483 AS race, '표정수련중' AS nickname, '울주 사진엔 전부 입이 열려요' AS title, '숨차서 그런가 찍힌 사진마다 표정이 한결같습니다. 다음엔 카메라 보이면 입부터 다물기로.' AS content, 11179 AS delay_minutes, 66 AS views
    UNION ALL SELECT 483 AS race, '쪽지한장' AS nickname, '9피크 배낭 속 편지' AS title, '딸이 몰래 넣어 둔 쪽지를 간식 꺼내다 발견했어요. 힘들면 그냥 내려오라는 말이 그렇게 고마웠습니다.' AS content, 6962 AS delay_minutes, 127 AS views
    -- 대회 526 · 후기 2개
    UNION ALL SELECT 526 AS race, '문수동보리' AS nickname, '양궁장에서 달리기라니' AS title, '문수 양궁장은 이름만 듣다가 유런 덕에 처음 가 봤어요. 애들이랑 다음에는 활 보러 오자고 약속했습니다.' AS content, 7689 AS delay_minutes, 126 AS views
    UNION ALL SELECT 526 AS race, '십일월끝' AS nickname, '울산에서 올해 하프 마무리' AS title, '후반에 속도가 떨어지긴 했어도 작년보다 4분 줄였네요. 작년 기록 캡처해 둔 거랑 나란히 놓고 혼자 흐뭇해하는 중.' AS content, 3506 AS delay_minutes, 3 AS views
    -- 대회 288 · 후기 8개
    UNION ALL SELECT 288 AS race, '영종살이' AS nickname, '씨사이드파크 바람 제대로' AS title, '5km 끝나고 머리가 한쪽으로 완전히 넘어갔어요. 바다 보면서 천천히 뛰려던 계획은 절반쯤 성공입니다.' AS content, 2203 AS delay_minutes, 44 AS views
    UNION ALL SELECT 288 AS race, '바다건너출근' AS nickname, '섬까지 와서 하프' AS title, '영종까지 오는 시간이 아까워 긴 걸로 넣었는데 이게 웬걸. 후반에 바람 맞으니까 10으로 할걸 싶었네요.' AS content, 9540 AS delay_minutes, 85 AS views
    UNION ALL SELECT 288 AS race, '인천공항옆집' AS nickname, '바다 쪽 햇빛 조심' AS title, '옆얼굴만 빨갛게 익었네요. 모자 썼다고 안심하고 귀 쪽을 빼먹었습니다. 10km 내내 바다 보느라 몰랐어요.' AS content, 5357 AS delay_minutes, 126 AS views
    UNION ALL SELECT 288 AS race, '바다유리' AS nickname, '씨사이드 첫 원정' AS title, '일찍 와서 차에서 바다 보면서 아침 먹었어요. 대회보다 이 조용한 삼십 분이 오래 기억날 것 같습니다.' AS content, 1174 AS delay_minutes, 3 AS views
    UNION ALL SELECT 288 AS race, '기다리는중' AS nickname, '씨사이드 아침 산책 겸' AS title, '친구 하프 뛰는 날 옆에서 기다릴 바엔 저도 뛰자 싶어 5km 신청했어요. 결과는 제가 더 신났네요.' AS content, 2745 AS delay_minutes, 9 AS views
    UNION ALL SELECT 288 AS race, '영종일출' AS nickname, '영종도 가는 길' AS title, '다리 건너면서 보이는 바다에 잠이 확 깼습니다. 인천 살면서도 섬 쪽 대회는 여행 같아요.' AS content, 9153 AS delay_minutes, 70 AS views
    UNION ALL SELECT 288 AS race, '장갑두짝' AS nickname, '씨사이드에서 놓친 장갑' AS title, '잃어버린 줄 알고 공원 한 바퀴 더 돌았는데 바람막이 안쪽에 있었습니다. 덕분에 정리운동 완료.' AS content, 4936 AS delay_minutes, 131 AS views
    UNION ALL SELECT 288 AS race, '반듯한어깨' AS nickname, '맞바람에 자세 점검' AS title, '반환하고 나니 몸이 자꾸 앞으로 숙여져서 어깨 펴는 생각만 했어요. 페이스는 좀 떨어져도 시야가 트이니 좋았습니다.' AS content, 719 AS delay_minutes, 13 AS views
    -- 대회 292 · 후기 5개
    UNION ALL SELECT 292 AS race, '아라뱃사공' AS nickname, '아라타워가 보이는데' AS title, '저 타워까지만 가자 하면서 뛰는데 생각보다 거리가 안 줄어요. 평소에 자전거로만 다니던 길이라 감이 없었습니다.' AS content, 2751 AS delay_minutes, 44 AS views
    UNION ALL SELECT 292 AS race, '계양산다람쥐' AS nickname, '인천 10K 첫 동반주' AS title, '앞에서 끌어 달랬더니 친구가 계속 뒤돌아보는 게 미안해서 열심히 뛰었습니다. 덕분에 처음으로 55분 안에 들었어요.' AS content, 9213 AS delay_minutes, 85 AS views
    UNION ALL SELECT 292 AS race, '뱃고동' AS nickname, '뱃길 따라 5km' AS title, '아빠가 배 구경하느라 멈추실 때마다 저도 덩달아 쉬었어요. 오늘 목표는 부녀 완주라 딱 좋았습니다.' AS content, 8022 AS delay_minutes, 74 AS views
    UNION ALL SELECT 292 AS race, '명품구도' AS nickname, '아라타워 앞 인증 줄' AS title, '찍을 때 서로 휴대폰 바꿔 가며 단체사진 남겼어요. 저희 찍어 주신 분 구도가 아주 예술입니다.' AS content, 3805 AS delay_minutes, 135 AS views
    UNION ALL SELECT 292 AS race, '발소리박자' AS nickname, '경인아라뱃길 하프' AS title, '처음엔 길이 단조롭게 느껴졌는데 발소리 듣다 보니 오히려 리듬 잡기 쉬웠습니다. 오랜만에 일정하게 뛰었네요.' AS content, 11108 AS delay_minutes, 17 AS views
    -- 대회 343 · 후기 3개
    UNION ALL SELECT 343 AS race, '운서역일번출구' AS nickname, '컬처런 사진 정리 중' AS title, '씨사이드파크에서 찍은 사진만 백 장이 넘네요. 정작 뛰는 사진은 하나도 없고 출발 전 브이 사진뿐입니다.' AS content, 9350 AS delay_minutes, 126 AS views
    UNION ALL SELECT 343 AS race, '바람막이필수' AS nickname, '하프 끝나고 갈아입을 옷' AS title, '뛸 때는 더워서 몰랐는데 멈추니까 바닷바람에 금방 식었어요. 가방에 얇은 겉옷 넣어 둔 게 신의 한 수.' AS content, 5167 AS delay_minutes, 3 AS views
    UNION ALL SELECT 343 AS race, '파랑에파랑' AS nickname, '컬처런 10km 코디 실패' AS title, '바다색에 맞춰 파랑으로 입고 갔는데 배경이랑 한 몸이 됐어요. 다음엔 주황으로 도전합니다.' AS content, 6891 AS delay_minutes, 78 AS views
    -- 대회 349 · 후기 4개
    UNION ALL SELECT 349 AS race, '만수동코알라' AS nickname, '인천대공원에서 10km' AS title, '꽃 보러만 오던 대공원이 이렇게 넓었나 싶었어요. 끝나고 문화마당에서 친구들하고 스트레칭하다 한참 앉아 있었네요.' AS content, 9624 AS delay_minutes, 44 AS views
    UNION ALL SELECT 349 AS race, '아침형인간실패' AS nickname, '대공원 들어갈 때부터 전력질주' AS title, '정문 도착하면 바로 집결지인 줄 알았습니다. 문화마당까지 뛰어서 갔더니 준비운동 따로 필요 없었어요.' AS content, 5441 AS delay_minutes, 85 AS views
    UNION ALL SELECT 349 AS race, '워밍업과다' AS nickname, '문화마당에서 몸풀기' AS title, '공원 한 바퀴 돌며 몸 푼다는 게 욕심내서 많이 걸었더니 경기 중반부터 다리가 무겁더라고요.' AS content, 2674 AS delay_minutes, 139 AS views
    UNION ALL SELECT 349 AS race, '초록호흡' AS nickname, '대공원 나무 냄새' AS title, '늘 아스팔트 길만 뛰다 초록 많은 곳에 오니 기분부터 달랐어요. 이왕 온 김에 끝나고도 한참 산책했습니다.' AS content, 9977 AS delay_minutes, 21 AS views
    -- 대회 267 · 후기 4개
    UNION ALL SELECT 267 AS race, '검암맘' AS nickname, '아시아드에서 네 살 차이 남매' AS title, '첫째가 둘째 기다려 줄까 걱정했는데 4km 내내 손잡아 주더라고요. 집에서도 이러면 얼마나 좋을까.' AS content, 9898 AS delay_minutes, 126 AS views
    UNION ALL SELECT 267 AS race, '풍선껌' AS nickname, '인천 어린이 마라톤의 주인공' AS title, '딸이 본인 배번호를 방문에 붙여 놨어요. 오늘 아침엔 유치원 선생님한테도 보여 준다고 떼어 갔습니다.' AS content, 4840 AS delay_minutes, 3 AS views
    UNION ALL SELECT 267 AS race, '가위바위보왕' AS nickname, '4km와 열 번의 가위바위보' AS title, '아이가 이기면 걷고 제가 이기면 뛰기로 했어요. 오늘따라 애가 왜 이렇게 잘하는지.' AS content, 4865 AS delay_minutes, 82 AS views
    UNION ALL SELECT 267 AS race, '달력스티커' AS nickname, '아시아드에서 약속 지켰어요' AS title, '작년엔 감기 걸려 못 갔는데 올해는 아이가 달력에 날짜까지 표시해 뒀더라고요. 완주하고 도장도 찍었습니다.' AS content, 648 AS delay_minutes, 143 AS views
    -- 대회 250 · 후기 7개
    UNION ALL SELECT 250 AS race, '목포역앞' AS nickname, '유달산과 바다가 한눈에' AS title, '목포는 먹으러만 왔는데 이번에 뛰며 본 풍경이 더 기억에 남습니다. 특히 바다 쪽으로 시야가 열릴 때 참 좋았어요.' AS content, 10737 AS delay_minutes, 44 AS views
    UNION ALL SELECT 250 AS race, '남도한바퀴' AS nickname, '종합경기장 집결 후기' AS title, '일찍 도착해서 차에서 눈 좀 붙인다는 게 깊이 잠들었습니다. 옆 차 문 닫는 소리 아니었으면 그대로 늦을 뻔했네요.' AS content, 6554 AS delay_minutes, 85 AS views
    UNION ALL SELECT 250 AS race, '항구의낮' AS nickname, '목포 항구 쪽 풍경' AS title, '전날 밤에 본 바다랑 아침에 뛰며 보는 바다가 전혀 다르네요. 동행이랑 어느 쪽이 더 좋은지 한참 얘기했습니다.' AS content, 7951 AS delay_minutes, 25 AS views
    UNION ALL SELECT 250 AS race, '유달산아래' AS nickname, '유달산 보면서 고향 생각' AS title, '학생 때 매일 보던 산인데 오랜만에 와서 그런지 새삼 멋있었습니다. 부모님한테 사진부터 보냈어요.' AS content, 3734 AS delay_minutes, 86 AS views
    UNION ALL SELECT 250 AS race, '목포삼대' AS nickname, '목포에서 3대가 모인 날' AS title, '저만 뛰고 부모님이랑 아이들은 응원하러 왔습니다. 도착하니 제 얘기보다 점심 메뉴 토론이 더 뜨거웠어요.' AS content, 11037 AS delay_minutes, 147 AS views
    UNION ALL SELECT 250 AS race, '보폭짧게' AS nickname, '오르막에서 짧게 짧게' AS title, '유달산 근처에서 보폭 줄이니까 걷는 분이랑 거의 나란히 가더라고요. 눈 마주치고 서로 웃었습니다.' AS content, 6820 AS delay_minutes, 29 AS views
    UNION ALL SELECT 250 AS race, '주차장탐험' AS nickname, '목포 종합경기장 집결 메모' AS title, '일행 차를 찾느라 배터리 꽤 썼습니다. 주차 위치를 사진으로 공유하는 게 훨씬 빠를 것 같아요.' AS content, 2603 AS delay_minutes, 90 AS views
    -- 대회 254 · 후기 3개
    UNION ALL SELECT 254 AS race, '나주배한쪽' AS nickname, '영산강정원에서 기브런' AS title, '기부하자는 말에 신청한 첫 5km예요. 걸을 생각으로 운동화 신고 갔다가 분위기에 휩쓸려 꽤 많이 뛰었습니다.' AS content, 8131 AS delay_minutes, 126 AS views
    UNION ALL SELECT 254 AS race, '혁신도시야간반' AS nickname, '오랜만에 햇빛 아래 10K' AS title, '항상 밤에만 뛰다가 나주에서 낮에 뛰니 눈이 부셨어요. 선글라스가 왜 필요한지 이번에 납득했습니다.' AS content, 3948 AS delay_minutes, 3 AS views
    UNION ALL SELECT 254 AS race, '기부하는별' AS nickname, '영산강에서 기부 첫걸음' AS title, '나주에 온 김에 기브런까지 하고 갑니다. 의미 있는 일에 참여하고 제 10km 기록도 남겨서 뿌듯해요.' AS content, 9906 AS delay_minutes, 151 AS views
    -- 대회 265 · 후기 5개
    UNION ALL SELECT 265 AS race, '산수유차' AS nickname, '구례 봄길 엄마랑 걸었어요' AS title, '공설운동장까지 가는 길부터 엄마가 꽃 이름 알려 주느라 바쁘셨어요. 5키로 내내 들은 이름 중 두 개는 기억납니다.' AS content, 4085 AS delay_minutes, 44 AS views
    UNION ALL SELECT 265 AS race, '지리산초입' AS nickname, '구례에서 하프 두 시간' AS title, '시계로 딱 두 시간 하고 6초. 물 마실 때 조금만 덜 쉬었으면 어땠을까 자꾸 생각나요.' AS content, 11422 AS delay_minutes, 85 AS views
    UNION ALL SELECT 265 AS race, '자전거한대' AS nickname, '지리산 자락에서 만난 봄' AS title, '구례는 차로 지나치기만 했는데 운동화로 천천히 다녀 보니 다음엔 자전거도 가져오고 싶어졌어요.' AS content, 4794 AS delay_minutes, 33 AS views
    UNION ALL SELECT 265 AS race, '인사성갑' AS nickname, '공설운동장엔 미리 가세요' AS title, '여유 있게 잡았다고 생각했는데 지인들 만나 인사하다 보니 시간이 모자랐습니다. 스트레칭은 미리 해 둘걸.' AS content, 577 AS delay_minutes, 94 AS views
    UNION ALL SELECT 265 AS race, '꽃피는골목' AS nickname, '구례 10키로 후 꽃구경' AS title, '다 뛰고 가족들이랑 걸었던 속도가 평소의 절반이었어요. 그만큼 봄길을 오래 봤다고 생각하렵니다.' AS content, 7880 AS delay_minutes, 155 AS views
    -- 대회 271 · 후기 4개
    UNION ALL SELECT 271 AS race, '녹차한모금' AS nickname, '보성 풀 완주 기념' AS title, '훈련 때 한 번도 못 가 본 32km 너머가 무서웠어요. 막상 가 보니 힘은 들어도 한 걸음씩 나가긴 하더군요.' AS content, 3484 AS delay_minutes, 126 AS views
    UNION ALL SELECT 271 AS race, '벌교꼬막' AS nickname, '녹차 마라톤 5km 나들이' AS title, '친척 집에 모여 전날부터 소풍 준비하듯 들떴습니다. 보성공설운동장에서 사촌들 다 같이 찍은 사진이 올해 가족사진 됐어요.' AS content, 10821 AS delay_minutes, 3 AS views
    UNION ALL SELECT 271 AS race, '차밭옆집' AS nickname, '보성 10km 달린 날' AS title, '고향 친구들과 십 년 만에 찍은 단체사진이 죄다 땀범벅입니다. 다들 바빠서 못 만난다더니 대회 신청하니까 모이네요.' AS content, 6638 AS delay_minutes, 44 AS views
    UNION ALL SELECT 271 AS race, '전남여행자' AS nickname, '녹차밭보다 먼저 온 곳' AS title, '여행 첫 일정이 보성공설운동장일 줄은 몰랐어요. 아내 하프 응원하려다가 저도 5키로 뛰고 왔습니다.' AS content, 3663 AS delay_minutes, 37 AS views
    -- 대회 321 · 후기 4개
    UNION ALL SELECT 321 AS race, '배시간확인' AS nickname, '섬에서 달린 열 킬로' AS title, '런포 아일랜드 덕분에 처음 가 본 곳입니다. 사람들 사이가 벌어지니 발소리랑 바람만 들리는 순간이 있었어요.' AS content, 5335 AS delay_minutes, 85 AS views
    UNION ALL SELECT 321 AS race, '여행하는문어' AS nickname, '여산 노인정 앞에서' AS title, '공터를 제대로 찾아온 건지 반신반의하다 운동복 입은 분들 보고 안심했어요. 뛰고 나서 마을 한 바퀴 더 걸었습니다.' AS content, 1152 AS delay_minutes, 126 AS views
    UNION ALL SELECT 321 AS race, '여산손님' AS nickname, '공터에 모인 사람들' AS title, '여산 마을에 하나둘 운동복 차림이 보이기 시작할 때부터 설렜어요. 출발 전까지 다들 섬에 어떻게 왔는지 얘기했습니다.' AS content, 10966 AS delay_minutes, 98 AS views
    UNION ALL SELECT 321 AS race, '문어친구' AS nickname, '섬에 두고 온 선글라스' AS title, '찾으러 또 가면 되지 했더니 친구가 자기 가방에서 꺼내 주네요. 다시 갈 핑계가 사라졌습니다.' AS content, 6749 AS delay_minutes, 159 AS views
    -- 대회 372 · 후기 8개
    UNION ALL SELECT 372 AS race, '무주반딧불' AS nickname, '소이나루에서 12km' AS title, '10은 짧고 하프는 길어서 골랐습니다. 마지막 2키로가 딱 제가 평소에 빼먹던 훈련 같더군요.' AS content, 1289 AS delay_minutes, 3 AS views
    UNION ALL SELECT 372 AS race, '구천동댁' AS nickname, '4km 같이 다녀왔어요' AS title, '아버지는 무주에서 풀 뛰고 저랑 엄마는 4km만 다녀왔습니다. 기다리는 시간에 둘이 오랜만에 긴 이야기 나눴어요.' AS content, 7751 AS delay_minutes, 44 AS views
    UNION ALL SELECT 372 AS race, '오후의약속' AS nickname, '풀 대신 24로 정한 이유' AS title, '무주에서 가족들이랑 오후 약속이 있어서 짧게 잡았는데도 마지막에 다급해졌습니다. 제 다리를 너무 믿었어요.' AS content, 2532 AS delay_minutes, 41 AS views
    UNION ALL SELECT 372 AS race, '딱팔킬로' AS nickname, '8km 이런 거리 좋네요' AS title, '5는 아쉽고 10은 좀 겁났는데 소이나루에서 딱 맞는 거리를 뛰었습니다. 다음 달엔 열까지 가 볼게요.' AS content, 9835 AS delay_minutes, 102 AS views
    UNION ALL SELECT 372 AS race, '삼각유부' AS nickname, '소이나루 공원에서 아침밥' AS title, '차 트렁크에 앉아서 싸 온 유부초밥 먹었어요. 무주까지 새벽 운전한 피로가 좀 풀리더군요.' AS content, 5618 AS delay_minutes, 163 AS views
    UNION ALL SELECT 372 AS race, '박수부대' AS nickname, '풀 뛰는 사람 옆에서' AS title, '저는 12라 일찍 끝났는데 계속 달리는 분들이 대단해 보였어요. 한참 박수 치다 손바닥이 빨개졌습니다.' AS content, 506 AS delay_minutes, 45 AS views
    UNION ALL SELECT 372 AS race, '여름부터' AS nickname, '네 번의 계절 끝에' AS title, '작년 여름부터 시작해 딱 일 년 만에 무주에서 풀 완주했습니다. 시계에 남은 첫 2km 기록이랑 비교하니 감개무량하네요.' AS content, 7809 AS delay_minutes, 106 AS views
    UNION ALL SELECT 372 AS race, '긴걸음할배' AS nickname, '할아버지랑 4km 약속' AS title, '천천히 걸어도 기다려 준다고 했는데 오히려 제가 사진 찍느라 계속 뒤처졌습니다. 할아버지 걸음이 장난 아니네요.' AS content, 3592 AS delay_minutes, 167 AS views
    -- 대회 376 · 후기 7개
    UNION ALL SELECT 376 AS race, '계곡물소리' AS nickname, '장수 쿨밸리 18K' AS title, '계곡이 가까워지면 소리부터 달라져서 그게 그렇게 반가웠습니다. 젖은 양말 갈아 신을 거 하나 더 챙길걸 그랬어요.' AS content, 9328 AS delay_minutes, 85 AS views
    UNION ALL SELECT 376 AS race, '안경에김서림' AS nickname, '18km에 세 시간 넘게' AS title, '로드 기록으로 돌아갈 버스 잡았다가 급하게 변경했어요. 장수 산길에선 시간 계산 새로 해야겠네요.' AS content, 5145 AS delay_minutes, 126 AS views
    UNION ALL SELECT 376 AS race, '계곡너머' AS nickname, '계곡 옆에선 목소리 높이기' AS title, '물소리에 앞에서 하는 말이 하나도 안 들렸어요. 그냥 웃고 따라갔는데 뭐 먹고 싶냐는 얘기였답니다.' AS content, 10895 AS delay_minutes, 49 AS views
    UNION ALL SELECT 376 AS race, '달그락가방' AS nickname, '장수 18K 배낭 무게' AS title, '혹시 몰라 이것저것 넣었더니 뛰면서 계속 달그락거렸어요. 다음엔 빈 공간부터 줄여야겠습니다.' AS content, 6678 AS delay_minutes, 110 AS views
    UNION ALL SELECT 376 AS race, '쿨한만두' AS nickname, '쿨밸리라는 이름 믿었는데' AS title, '오를 땐 열이 확 올라 시원한지도 모르다가 잠깐 멈추니까 산바람이 느껴지더군요. 물소리가 참 좋았습니다.' AS content, 2461 AS delay_minutes, 171 AS views
    UNION ALL SELECT 376 AS race, '장수슬리퍼' AS nickname, '장수종합경기장에 차 두고' AS title, '차에 갈아 신을 슬리퍼 준비한 친구가 오늘의 승자입니다. 전 젖은 신발 그대로 집까지 갔네요.' AS content, 9764 AS delay_minutes, 53 AS views
    UNION ALL SELECT 376 AS race, '산길동료' AS nickname, '돌길 앞에서 느려져도' AS title, '뒤에서 오시던 분이 편하게 가라고 해 주셔서 마음이 놓였습니다. 산에서 들은 말 한마디가 오래 가네요.' AS content, 5547 AS delay_minutes, 114 AS views
    -- 대회 386 · 후기 8개
    UNION ALL SELECT 386 AS race, '밤산책자' AS nickname, '논개사당에서 출발한 밤' AS title, '13K 뛰면서 앞사람 불빛이 나무 사이로 사라질 때마다 살짝 겁났습니다. 뒤에서 누가 따라오면 괜히 든든했어요.' AS content, 3842 AS delay_minutes, 3 AS views
    UNION ALL SELECT 386 AS race, '렌턴두개' AS nickname, '장수 37K 밤새 걸은 느낌' AS title, '야간 산길은 발밑만 보게 돼서 목이 이렇게 뻐근할 줄 몰랐네요. 골인하고 제일 먼저 한 게 하늘 보기였습니다.' AS content, 11179 AS delay_minutes, 44 AS views
    UNION ALL SELECT 386 AS race, '이마에해' AS nickname, '헤드랜턴 켠 우리 셋' AS title, '논개사당에서 불빛 맞춰 놓고 사진 찍었는데 이마에 작은 해가 세 개 떠 있어요.' AS content, 1330 AS delay_minutes, 175 AS views
    UNION ALL SELECT 386 AS race, '별세는밤' AS nickname, '장수 밤길 13키로' AS title, '낮에 익숙하던 나무도 밤엔 다르게 보이네요. 잠깐 올려다본 별이 오늘 본 것 중 제일 예뻤습니다.' AS content, 7738 AS delay_minutes, 57 AS views
    UNION ALL SELECT 386 AS race, '불빛하나' AS nickname, '라이트 각도 조절' AS title, '너무 가까이 비춰서 목만 숙이고 있더라고요. 앞서 가는 분이 알려 주신 대로 조금 올리니 한결 낫더군요.' AS content, 3521 AS delay_minutes, 118 AS views
    UNION ALL SELECT 386 AS race, '하천야간조' AS nickname, '퇴근 후 야간훈련의 결과' AS title, '집 앞 하천에선 나름 날아다녔는데 장수 산길은 딴 세상이었어요. 37K 무사히 마친 걸로 만족합니다.' AS content, 10824 AS delay_minutes, 179 AS views
    UNION ALL SELECT 386 AS race, '날벌레사절' AS nickname, '날벌레와의 동행' AS title, '불빛이 저한테만 있는 것도 아닌데 왜 이렇게 몰리는지. 사진 보니 얼굴 앞에 점이 수십 개네요.' AS content, 6607 AS delay_minutes, 61 AS views
    UNION ALL SELECT 386 AS race, '온수한잔' AS nickname, '다 뛰고 따뜻한 물 한 잔' AS title, '보온병 들고 기다려 준 남동생 덕에 살았습니다. 밤에 산 타는 누나 이해 못 한다더니 챙길 건 다 챙겨 왔네요.' AS content, 2390 AS delay_minutes, 122 AS views
    -- 대회 411 · 후기 7개
    UNION ALL SELECT 411 AS race, '홍로사과' AS nickname, '사과 코스 이름만 귀여움' AS title, '16K 만만하게 봤다가 장수에서 제대로 운동하고 갑니다. 토마토 신청한 친구들이 먼저 끝내고 놀리더라고요.' AS content, 8436 AS delay_minutes, 85 AS views
    UNION ALL SELECT 411 AS race, '토마토두알' AS nickname, '레드푸드 온 가족 취향대로' AS title, '저는 토마토 10K 남편은 오미자 5K. 내년엔 거리 바꾸자고 했더니 남편이 그냥 오미자 두 번 뛰겠답니다.' AS content, 3378 AS delay_minutes, 126 AS views
    UNION ALL SELECT 411 AS race, '오미자에이드' AS nickname, '장수에서 짧게 달리고' AS title, '오미자 5K 완주하고 체험관 근처에서 사진 찍으며 기다렸습니다. 사과 코스 다녀온 동생이 제 간식까지 가져갔어요.' AS content, 10715 AS delay_minutes, 3 AS views
    UNION ALL SELECT 411 AS race, '말달리자' AS nickname, '말역사체험관에서 찍은 말 포즈' AS title, '레드푸드라 빨간 옷 맞춰 입고 갔어요. 말처럼 뛰는 사진 찍다가 본 경기 전에 벌써 땀 뺐습니다.' AS content, 9693 AS delay_minutes, 183 AS views
    UNION ALL SELECT 411 AS race, '토마토장수' AS nickname, '토마토 10K 첫 참가' AS title, '엄마가 사과 사 오랬는데 종목 이름에 정신 팔려 진짜로 토마토만 사 갔네요.' AS content, 5476 AS delay_minutes, 65 AS views
    UNION ALL SELECT 411 AS race, '빠른아내' AS nickname, '장수 사과 코스 부부 후기' AS title, '남편이랑 16 뛰고 서로 기록 안 묻기로 했는데 집에 오자마자 운동 앱으로 확인했습니다. 제가 12초 빨랐어요.' AS content, 1259 AS delay_minutes, 126 AS views
    UNION ALL SELECT 411 AS race, '오미자단맛' AS nickname, '오미자 다섯 가지 맛' AS title, '처음엔 달고 끝엔 쓰다고 친구가 그러더니 진짜 4km부터 힘들더라고요. 이름 잘 지었습니다.' AS content, 7667 AS delay_minutes, 8 AS views
    -- 대회 364 · 후기 7개
    UNION ALL SELECT 364 AS race, '덕유산솔방울' AS nickname, '베리로드 19K 첫 도전' AS title, '덕유산 광장에 가니 장비 제대로 갖춘 분들이 많아서 긴장했습니다. 제 속도로 올라가니까 생각보다 오래 버틸 만했어요.' AS content, 7972 AS delay_minutes, 44 AS views
    UNION ALL SELECT 364 AS race, '흙길좋아' AS nickname, '무주 내려오는 길이 아쉽네요' AS title, '발밑만 신경 쓰다 보니 사진 한 장 안 찍었더군요. 다음엔 중간에 풍경 볼 시간까지 넣어서 오려고요.' AS content, 3789 AS delay_minutes, 85 AS views
    UNION ALL SELECT 364 AS race, '산새봄' AS nickname, '무주 트레일 입문기' AS title, '19km에 배낭까지 메고 뛰자니 첫 오르막부터 정신 번쩍 들었습니다. 평지에서 연습한 게 전부였거든요.' AS content, 3450 AS delay_minutes, 69 AS views
    UNION ALL SELECT 364 AS race, '단짝발견' AS nickname, '덕유산에서 찾은 단짝' AS title, '걷는 속도도 쉬는 주기도 비슷한 분과 거의 끝까지 같이 왔습니다. 다음에 또 산에서 뵈어요.' AS content, 10753 AS delay_minutes, 130 AS views
    UNION ALL SELECT 364 AS race, '출근길비틀' AS nickname, '베리로드 다음 날 출근길' AS title, '버스에서 내릴 때 허벅지에 힘이 안 들어가 뒤로 내릴 뻔했어요. 산에서 내려오는 연습 좀 해야겠네요.' AS content, 6536 AS delay_minutes, 12 AS views
    UNION ALL SELECT 364 AS race, '이른광장' AS nickname, '국립공원 광장에서 몸풀기' AS title, '일찍 도착한 덕에 두 눈으로 산 구경 실컷 했습니다. 달리기 시작하니 돌 뿌리만 보이더라고요.' AS content, 2319 AS delay_minutes, 73 AS views
    UNION ALL SELECT 364 AS race, '주저앉기' AS nickname, '19K의 마지막 사진' AS title, '완주하자마자 바닥에 주저앉았는데 친구가 그 순간을 찍었습니다. 활짝 웃는 것보다 그게 더 마음에 들어요.' AS content, 9622 AS delay_minutes, 134 AS views
    -- 대회 315 · 후기 10개
    UNION ALL SELECT 315 AS race, '김녕바게트' AS nickname, '빵 먹기 전 딱 5km' AS title, '구좌체육공원에서 친구랑 출발 전에 빵집 리스트부터 짰습니다. 숙소 돌아가 보니 뛴 시간보다 빵 고른 시간이 더 길어요.' AS content, 9686 AS delay_minutes, 126 AS views
    UNION ALL SELECT 315 AS race, '월정리파랑' AS nickname, '제주 첫 원정 10km' AS title, '렌터카에 모자 두고 온 게 내내 생각났어요. 김녕 햇빛에 이마만 예쁘게 탔습니다.' AS content, 5503 AS delay_minutes, 3 AS views
    UNION ALL SELECT 315 AS race, '접이가방' AS nickname, '구좌 아침 빵지순례' AS title, '짐에 운동화 넣느라 공간이 없어 빵을 몇 개 못 샀습니다. 같이 간 언니는 접이식 가방까지 챙겨 왔더군요.' AS content, 5405 AS delay_minutes, 16 AS views
    UNION ALL SELECT 315 AS race, '구좌사람' AS nickname, '김녕에서 딱 오천 미터' AS title, '5키로 신청하고 연습도 정확히 5만 했는데 숙소부터 체육공원까지 걷는 거리를 빼먹었네요. 아침부터 활동량 초과 달성.' AS content, 1188 AS delay_minutes, 77 AS views
    UNION ALL SELECT 315 AS race, '오븐예열' AS nickname, '공원에서 만난 빵 동호회' AS title, '다들 달리기 모임인 줄 알았는데 제빵 수업 같이 듣던 분들이래요. 저희도 다음엔 앞치마 맞춰 입고 오려고요.' AS content, 8491 AS delay_minutes, 138 AS views
    UNION ALL SELECT 315 AS race, '가방주인' AS nickname, '10K 원정 짐 분실 소동' AS title, '가방이 똑같아서 친구랑 바꿔 들고 숙소까지 왔습니다. 제주 떠나기 전에 알아서 다행이에요.' AS content, 3379 AS delay_minutes, 20 AS views
    UNION ALL SELECT 315 AS race, '제주또갈래' AS nickname, '첫 제주 러닝은 김녕' AS title, '전날 렌터카로 지나가며 봐 둔 길에 아침부터 러너들이 보이니 설레더라고요. 이제 여행 갈 때마다 대회 찾아볼 듯.' AS content, 10682 AS delay_minutes, 81 AS views
    UNION ALL SELECT 315 AS race, '흑돼지세점' AS nickname, '빵빵런 전날의 고민' AS title, '흑돼지를 더 먹을지 말지 고민했던 시간이 아까웠어요. 어차피 다음 날 10키로 다 뛰고 또 먹으러 갔거든요.' AS content, 6465 AS delay_minutes, 142 AS views
    UNION ALL SELECT 315 AS race, '이모조카' AS nickname, '구좌에서 이모랑 나란히' AS title, '이모가 제주 이사하고 자주 못 만났는데 대회 핑계로 놀러 왔습니다. 오랜만에 둘이 말할 시간도 길어서 좋았어요.' AS content, 2248 AS delay_minutes, 24 AS views
    UNION ALL SELECT 315 AS race, '빵열쇠' AS nickname, '빵 모양 키링 달고' AS title, '달릴 때마다 가방에 달린 크루아상이 등을 툭툭 쳐서 중간에 떼고 뛰었어요. 사진으로는 예뻤는데 실전은 다르네요.' AS content, 9551 AS delay_minutes, 85 AS views
    -- 대회 333 · 후기 6개
    UNION ALL SELECT 333 AS race, '성산일출봉옆' AS nickname, '일출고성운동장이 들썩들썩' AS title, '제주국제관광마라톤 이름답게 여기저기서 다른 말이 들렸어요. 하프 뛰다 자꾸 마주친 분이랑 말없이 엄지 척 주고받았습니다.' AS content, 4200 AS delay_minutes, 44 AS views
    UNION ALL SELECT 333 AS race, '고기국수한그릇' AS nickname, '제주에서 세 번째 풀' AS title, '기록은 세 번 중 꼴찌입니다. 그래도 마지막까지 웃으면서 들어간 게 처음이라 이번 사진이 제일 마음에 들어요.' AS content, 10662 AS delay_minutes, 85 AS views
    UNION ALL SELECT 333 AS race, '당근주스' AS nickname, '제주 원정 짐 싸기' AS title, '신발만큼은 기내에 들고 탔습니다. 정작 꼭 쓰던 모자는 집 현관에 걸어 두고 왔네요.' AS content, 6479 AS delay_minutes, 126 AS views
    UNION ALL SELECT 333 AS race, '성산바라기' AS nickname, '10km 뛰고 카페에서' AS title, '창가에 앉아 아직 뛰는 분들 보는데 괜히 같이 뭉클해져서 다시 나가 응원했습니다.' AS content, 2296 AS delay_minutes, 3 AS views
    UNION ALL SELECT 333 AS race, '돌하르방옆' AS nickname, '풀 완주하고 다음 날' AS title, '제주까지 왔으니 오름도 가자는 계획은 일어나자마자 취소했어요. 숙소 앞 바다만 실컷 봤습니다.' AS content, 9633 AS delay_minutes, 44 AS views
    UNION ALL SELECT 333 AS race, '성산바람' AS nickname, '일출고성에서 들은 여러 말' AS title, '옆에서 외국인 참가자분이 건넨 인사에 얼떨결에 한국말로 대답했어요. 알아듣고 웃으셔서 덩달아 웃었습니다.' AS content, 5334 AS delay_minutes, 146 AS views
    -- 대회 344 · 후기 2개
    UNION ALL SELECT 344 AS race, '오름수첩' AS nickname, '유채꽃 프라자 찾아가는 길' AS title, '내비에 목적지 미리 찍어 둬서 다행이었습니다. 10K 끝나고 돌아가는 길에 아침에 못 본 오름들이 눈에 들어왔어요.' AS content, 9770 AS delay_minutes, 85 AS views
    UNION ALL SELECT 344 AS race, '제주사는육지인' AS nickname, '30K 오름 오를 때마다' AS title, '이름처럼 계속 오르네요 ㅎㅎ 뒤돌아볼 때마다 지나온 길이 줄처럼 보여서 신기했습니다.' AS content, 5587 AS delay_minutes, 126 AS views
    -- 대회 436 · 후기 2개
    UNION ALL SELECT 436 AS race, '한라구름' AS nickname, '트랜스제주 60 마쳤습니다' AS title, '한라산에서 발목에 힘이 풀려 몇 번 멈췄어요. 완주하고 제일 먼저 든 생각은 이제 배낭 내려도 된다 였습니다.' AS content, 6289 AS delay_minutes, 3 AS views
    UNION ALL SELECT 436 AS race, '산길초보윤' AS nickname, '20km로도 벅찬 하루' AS title, '긴 코스 참가자들 장비 보며 신기해하다가 막상 뛰니 제 신발끈 묶기도 바빴습니다. 제주 흙이 아직도 밑창에 남아 있어요.' AS content, 2106 AS delay_minutes, 44 AS views
    -- 대회 455 · 후기 10개
    UNION ALL SELECT 455 AS race, '한림돌담' AS nickname, '풍차런에 바람이 빠질 리가' AS title, '한림에서 출발 전에 머리 단단히 묶고 갔는데 잔머리는 어쩔 수가 없네요. 5K 사진이 전부 사자머리.' AS content, 2243 AS delay_minutes, 85 AS views
    UNION ALL SELECT 455 AS race, '서쪽노을' AS nickname, '제주 여행 첫날 10km' AS title, '짐 풀기도 전에 달리러 갔습니다. 일행은 느지막이 아침 먹고 저는 땀범벅으로 합류했어요. 각자 취향 존중해 준 친구들 고맙다!' AS content, 9580 AS delay_minutes, 126 AS views
    UNION ALL SELECT 455 AS race, '한림배구경' AS nickname, '한림항 아침 산책부터' AS title, '출발 전에 배 구경하다가 단체 사진 찍는 시간 놓쳤습니다. 한림까지 와서 혼자 합성될 줄이야.' AS content, 1117 AS delay_minutes, 28 AS views
    UNION ALL SELECT 455 AS race, '풍차한바퀴' AS nickname, '날개 돌아가는 속도' AS title, '풍차가 돌아가는 걸 보고 오늘 기록 욕심은 접었습니다. 10km 무사히 즐기고 온 걸로 충분해요.' AS content, 8420 AS delay_minutes, 89 AS views
    UNION ALL SELECT 455 AS race, '따뜻한잔' AS nickname, '제주 서쪽에서 첫 5K' AS title, '바람에 얼굴이 얼얼했는데 끝나고 마신 따뜻한 라떼가 정말 맛있었습니다. 다음번엔 장갑도 챙겨야겠어요.' AS content, 4203 AS delay_minutes, 150 AS views
    UNION ALL SELECT 455 AS race, '점프다섯' AS nickname, '풍차 앞 점프샷' AS title, '일행 다섯 명이 동시에 뜬 사진을 드디어 건졌어요. 다 뛰고 점프를 열 번 넘게 한 건 좀 무리였습니다.' AS content, 10611 AS delay_minutes, 32 AS views
    UNION ALL SELECT 455 AS race, '바다할매' AS nickname, '수협 근처에서 나는 냄새' AS title, '바닷가 사는 할머니 댁 생각이 나더라고요. 대회 끝나고 오랜만에 안부 전화 드렸습니다.' AS content, 6394 AS delay_minutes, 93 AS views
    UNION ALL SELECT 455 AS race, '창가자리' AS nickname, '한림행 버스 창가에서' AS title, '가는 내내 조용하던 러너들이 돌아올 때는 서로 기록 묻느라 바쁘더라고요. 저도 옆 분이랑 친구 됐어요.' AS content, 2177 AS delay_minutes, 154 AS views
    UNION ALL SELECT 455 AS race, '반팔두벌' AS nickname, '커플 운동복의 최후' AS title, '제주 바람에 겉옷을 못 벗어서 맞춰 입은 반팔은 숙소에서만 찍었네요. 그래도 색 고른 보람은 있었습니다.' AS content, 9480 AS delay_minutes, 36 AS views
    UNION ALL SELECT 455 AS race, '제주렌터카' AS nickname, '제주도민 친구에게 감사' AS title, '풍차런 전날 공항에서 데려다 주고 아침엔 한림까지 같이 와 줬어요. 10키로 다 뛴 저보다 친구가 더 피곤해 보였음.' AS content, 5263 AS delay_minutes, 97 AS views
    -- 대회 252 · 후기 5개
    UNION ALL SELECT 252 AS race, '은행잎한장' AS nickname, '현충사 앞에서 4km' AS title, '어릴 때 소풍 오던 은행나무길에 제 아이랑 왔어요. 손잡고 걷다가 나무 사이로 둘이 짧게 달리기도 했습니다.' AS content, 1077 AS delay_minutes, 3 AS views
    UNION ALL SELECT 252 AS race, '온양온천역' AS nickname, '백의종군길 하프의 끝' AS title, '아산에 연습하러 몇 번 와 본 덕인지 후반에 익숙한 길이 나오니 안심됐습니다. 혼자 연습할 때보다 6분 빨랐네요.' AS content, 8414 AS delay_minutes, 44 AS views
    UNION ALL SELECT 252 AS race, '은행나무옆' AS nickname, '현충사 은행나무 아래' AS title, '아침 산책하시는 분들 사이에서 혼자 스트레칭하다 동네 어르신한테 자세 교정까지 받았습니다.' AS content, 1046 AS delay_minutes, 158 AS views
    UNION ALL SELECT 252 AS race, '장군의마음' AS nickname, '아산에서 풀 처음' AS title, '후반에 혼자 속으로 이순신 장군님 찾으면서 뛰었어요. 완주하고 나서야 왜 그랬나 싶어 웃음이 났습니다.' AS content, 8349 AS delay_minutes, 40 AS views
    UNION ALL SELECT 252 AS race, '누나응원' AS nickname, '백의종군길 10키로 동행' AS title, '동생이 생전 처음 열을 채운 날이라 결승점에서 제가 더 신났어요. 가족들한테 자랑도 제가 다 했습니다.' AS content, 4132 AS delay_minutes, 101 AS views
    -- 대회 280 · 후기 5개
    UNION ALL SELECT 280 AS race, '대천조개' AS nickname, '머드보다 모래가 더 오래감' AS title, '대천해수욕장에서 신나게 사진 찍고 왔더니 차 안에 모래가 한가득입니다. 5km보다 청소가 더 힘들었음.' AS content, 9116 AS delay_minutes, 85 AS views
    UNION ALL SELECT 280 AS race, '보령댁' AS nickname, '임해 하프 끝나고 발 담그기' AS title, '신발 벗고 바닷물에 발부터 담갔습니다. 옆에서 애들이 같이 놀자는데 아빠는 여기까지가 한계다.' AS content, 4933 AS delay_minutes, 126 AS views
    UNION ALL SELECT 280 AS race, '거수경례' AS nickname, '임해 10키로와 모자 챙' AS title, '대천 쪽 바람에 모자가 벗겨질까 손이 자꾸 머리로 갔어요. 사진만 보면 내내 경례하며 달린 사람 같습니다.' AS content, 10540 AS delay_minutes, 162 AS views
    UNION ALL SELECT 280 AS race, '소파에착석' AS nickname, '보령에서 이른 휴가' AS title, '여름휴가 첫날을 하프로 열었더니 이후 이틀은 숙소 소파랑 한 몸이 됐습니다. 가족들한테 미안하네요.' AS content, 6323 AS delay_minutes, 44 AS views
    UNION ALL SELECT 280 AS race, '바지젖음' AS nickname, '바다에 들어갈 건 아니었는데' AS title, '러닝복 그대로 발만 담글 생각이었어요. 파도 한 번에 반바지까지 다 젖어서 그냥 놀았습니다.' AS content, 2106 AS delay_minutes, 105 AS views
    -- 대회 294 · 후기 10개
    UNION ALL SELECT 294 AS race, '모시송편' AS nickname, '한산모시 5K 가족런' AS title, '할머니 댁이 서천이라 사촌들이랑 맞춰서 신청했습니다. 친척들 응원 소리 덕에 멀리서도 우리 가족 위치가 다 들렸네요.' AS content, 9390 AS delay_minutes, 3 AS views
    UNION ALL SELECT 294 AS race, '장항선창가' AS nickname, '모시체육관에서 오랜만에 재회' AS title, '예전 동호회 분들을 여기서 다시 만났습니다. 10km 같이 뛰는 동안 밀린 근황 다 들었네요.' AS content, 5207 AS delay_minutes, 44 AS views
    UNION ALL SELECT 294 AS race, '한산꼬마' AS nickname, '한산모시 가족런 두 번째' AS title, '지난번엔 손잡고 걷던 애가 이번엔 엄마 빨리 오라며 돌아보네요. 일 년 사이에 이렇게 크다니요.' AS content, 9409 AS delay_minutes, 166 AS views
    UNION ALL SELECT 294 AS race, '외가댁지기' AS nickname, '서천 외갓집 가는 길' AS title, '운동복 차림으로 찾아뵈니 할머니가 달리기 해서 뭐 받았냐고 물으셨어요. 배번호 보여드리니까 일등인 줄 아십니다.' AS content, 5192 AS delay_minutes, 48 AS views
    UNION ALL SELECT 294 AS race, '마지막가속' AS nickname, '10km 막판에 만난 바람' AS title, '한산모시체육관 쪽으로 돌아오는데 순간 시원해서 저절로 속도가 붙었습니다. 마지막 구간 기록이 제일 빨랐어요.' AS content, 975 AS delay_minutes, 109 AS views
    UNION ALL SELECT 294 AS race, '모시셔츠' AS nickname, '모시옷 입고 올걸' AS title, '친구 아버지가 시원한 모시 셔츠 입고 응원 오셨는데 저희 중 제일 대회랑 잘 어울리셨어요.' AS content, 8278 AS delay_minutes, 170 AS views
    UNION ALL SELECT 294 AS race, '엄마찾기' AS nickname, '엄마와 각자 5K' AS title, '출발은 같이 해 놓고 사진 찍는다고 멈춘 사이에 엄마가 사라졌습니다. 그 뒤로 한 번도 못 따라잡았어요.' AS content, 4061 AS delay_minutes, 52 AS views
    UNION ALL SELECT 294 AS race, '머리끈하나' AS nickname, '한산에서 주운 작은 인연' AS title, '떨어뜨린 머리끈을 뒤에서 주워다 주신 분 만났어요. 나중에 같은 식당에서 또 마주쳐 인사드렸습니다.' AS content, 11364 AS delay_minutes, 113 AS views
    UNION ALL SELECT 294 AS race, '길치삼총사' AS nickname, '동네 친구 셋의 서천 여행' AS title, '운전 담당 길 찾기 담당 응원 담당 정해 갔는데 셋 다 길을 몰라서 조금 늦었어요. 다음엔 경로 예습부터.' AS content, 6252 AS delay_minutes, 174 AS views
    UNION ALL SELECT 294 AS race, '송편가게' AS nickname, '5키로 달리고 모시송편' AS title, '아버지가 사 놓으신 송편을 차 안에서 넷이 나눠 먹었어요. 완주 사진보다 먹는 사진이 더 잘 나왔습니다.' AS content, 2035 AS delay_minutes, 56 AS views
    -- 대회 336 · 후기 2개
    UNION ALL SELECT 336 AS race, '아산야경' AS nickname, '지중해마을 골목 사진' AS title, '라이트런 끝나고 친구랑 건물 앞에서 서로 사진 찍어 주다 늦게 들어갔어요. 5키로라 덜 지쳐서 좋았습니다.' AS content, 3904 AS delay_minutes, 85 AS views
    UNION ALL SELECT 336 AS race, '빛나는신끈' AS nickname, '짧고 굵게 다녀온 아산' AS title, '처음으로 야광 신발끈 달고 뛰었습니다. 본인은 발을 안 보니 모르겠고 뒤에서 뛰던 동생만 신났네요.' AS content, 11241 AS delay_minutes, 126 AS views
    -- 대회 428 · 후기 4개
    UNION ALL SELECT 428 AS race, '공주밤톨' AS nickname, '32K가 있어서 신청했어요' AS title, '가을 풀 대비해서 긴 거리 뛰어 볼 기회가 필요했는데 공주백제가 딱이었어요. 28부터 갑자기 느려진 게 숙제입니다.' AS content, 1298 AS delay_minutes, 3 AS views
    UNION ALL SELECT 428 AS race, '금강철교' AS nickname, '공주시민운동장으로 돌아오는 길' AS title, '하프 마지막에 옆에 계시던 분과 보폭이 맞아 나란히 왔습니다. 말 한마디 안 했지만 많이 의지가 됐어요.' AS content, 7760 AS delay_minutes, 44 AS views
    UNION ALL SELECT 428 AS race, '알밤줍기' AS nickname, '공주 풀 후반에 만난 분' AS title, '제가 걷기 시작할 때마다 같이 가자던 노란 조끼 선생님 덕분에 몇 번을 다시 뛰었습니다. 인사를 제대로 못 드렸어요.' AS content, 3577 AS delay_minutes, 85 AS views
    UNION ALL SELECT 428 AS race, '곰나루초보' AS nickname, '32 처음 뛰어 봅니다' AS title, '하프 통과하고도 10km 넘게 남았다는 게 충격이었어요. 가져간 젤 나눠 먹는 시간으로 구간을 쪼개니 한결 나았습니다.' AS content, 10914 AS delay_minutes, 126 AS views
    -- 대회 257 · 후기 6개
    UNION ALL SELECT 257 AS race, '음성고추' AS nickname, '반기문 4.2km 꼬마 완주자' AS title, '조카가 42키로의 딱 십분의 일이냐고 묻더라고요. 거의 맞는다고 하니 자기도 언젠가 풀 뛸 거라네요.' AS content, 2411 AS delay_minutes, 3 AS views
    UNION ALL SELECT 257 AS race, '감곡복숭아' AS nickname, '음성에서 첫 풀 도전기' AS title, '30까지는 계획대로였는데 그 뒤부터 물 마실 때마다 다시 뛰기가 어려웠습니다. 제일 힘들었던 건 주차한 차까지 걷는 길.' AS content, 9748 AS delay_minutes, 44 AS views
    UNION ALL SELECT 257 AS race, '대소면주민' AS nickname, '음성 하프 100분 도전' AS title, '1시간 41분 나왔습니다. 멀어지는 앞 그룹을 초반에 억지로 따라간 게 아쉽지만 다음 목표가 확실해졌어요.' AS content, 5565 AS delay_minutes, 85 AS views
    UNION ALL SELECT 257 AS race, '사진첩세권' AS nickname, '반기문 대회 10K 3년째' AS title, '매년 같은 자리에서 찍은 사진을 붙여 봤어요. 운동화는 계속 바뀌는데 자세는 그대로네요.' AS content, 9338 AS delay_minutes, 117 AS views
    UNION ALL SELECT 257 AS race, '동명이인A' AS nickname, '음성에서 만난 비슷한 이름' AS title, '응원단이 제 이름 부르는 줄 알고 손 흔들었는데 옆 분도 똑같이 흔들고 계셨어요. 두 분 덕에 잠깐 웃었습니다.' AS content, 5121 AS delay_minutes, 178 AS views
    UNION ALL SELECT 257 AS race, '빠른산책' AS nickname, '4.2가 반가운 이유' AS title, '부모님이랑 천천히 한 시간 안에 다녀오기 딱 좋았어요. 일찍 끝나서 풀 선두 들어오는 것도 봤습니다.' AS content, 904 AS delay_minutes, 60 AS views
    -- 대회 357 · 후기 9개
    UNION ALL SELECT 357 AS race, '충주호물결' AS nickname, '종합운동장 앞에서 시작한 약속' AS title, '작년에 친구랑 올해는 둘 다 10km 뛰자고 했는데 드디어 지켰네요. 서로 못 믿어서 신청 화면까지 캡처해 보냈던 사이입니다.' AS content, 6267 AS delay_minutes, 126 AS views
    UNION ALL SELECT 357 AS race, '탄금대아침' AS nickname, '충주 하프 무사히' AS title, '첫 5km 천천히 가자고 정해 놓고 또 신났어요. 남은 거리가 줄수록 말수도 같이 줄었습니다.' AS content, 2084 AS delay_minutes, 3 AS views
    UNION ALL SELECT 357 AS race, '검진완료' AS nickname, '충주 5km부터 시작' AS title, '회사 건강검진 끝나고 운동하자는 얘기만 석 달 하다 드디어 움직였습니다. 다음 주에도 모이자는 말까지 나왔어요.' AS content, 8207 AS delay_minutes, 121 AS views
    UNION ALL SELECT 357 AS race, '여행은나중에' AS nickname, '탄금대 다녀온 다음 날' AS title, '전날 관광하다 너무 많이 걸어서 그런가 첫발부터 허벅지가 묵직했어요. 다음 원정은 달리고 나서 구경합니다.' AS content, 3990 AS delay_minutes, 182 AS views
    UNION ALL SELECT 357 AS race, '왕큰막내' AS nickname, '종합운동장 계단에 앉아서' AS title, '하프 마친 동생 신발끈 풀어 주다가 어릴 때 생각났습니다. 저보다 한 뼘은 큰데 여전히 막내네요.' AS content, 11293 AS delay_minutes, 64 AS views
    UNION ALL SELECT 357 AS race, '열번째도전' AS nickname, '열 번째 10키로는 충주' AS title, '운동 앱에서 대회 기록만 모아 보니 딱 열 개예요. 첫 기록보다 11분 줄었습니다. 천천히라도 느는 맛이 있네요.' AS content, 7076 AS delay_minutes, 125 AS views
    UNION ALL SELECT 357 AS race, '충주친구' AS nickname, '충주에서 동반 완주 실패' AS title, '친구가 막판에 달려 나가길래 무슨 일인가 했더니 화장실이 급했대요. 덕분에 둘 다 기록 세웠습니다.' AS content, 1964 AS delay_minutes, 7 AS views
    UNION ALL SELECT 357 AS race, '따끈어묵' AS nickname, '충주 생각하면 사과였는데' AS title, '이제는 운동장 근처에서 새벽에 먹은 따뜻한 어묵이 먼저 떠오르네요. 긴장한 속이 좀 편해졌어요.' AS content, 9267 AS delay_minutes, 68 AS views
    UNION ALL SELECT 357 AS race, '짐까지완주' AS nickname, '길게 찍힌 하프 기록' AS title, '결승 들어와서 시계를 멈춘다는 게 가방 찾고 나서야 생각났어요. 제 기록엔 짐 찾는 시간까지 포함됐습니다.' AS content, 5050 AS delay_minutes, 129 AS views
    -- 대회 388 · 후기 5개
    UNION ALL SELECT 388 AS race, '청풍명월' AS nickname, '금수산 13K 다녀왔습니다' AS title, '힐하우스 쪽에서 보는 경치에 반해서 출발도 전에 폰 배터리를 너무 썼어요. 산에 들어가서는 사진 아껴 찍었습니다.' AS content, 7981 AS delay_minutes, 44 AS views
    UNION ALL SELECT 388 AS race, '제천약초' AS nickname, '산악 22K 내리막 숙제' AS title, '올라갈 때 추월했던 분들이 내려갈 때 전부 저를 지나가셨어요. 돌길에선 발 놓을 자리 찾는 데만 한세월입니다.' AS content, 3798 AS delay_minutes, 85 AS views
    UNION ALL SELECT 388 AS race, '청풍호수' AS nickname, '힐하우스 앞 청풍호' AS title, '출발 전에 보이는 물빛이 참 고요해서 마음이 가라앉더라고요. 정작 산에 들어가서는 심장이 아주 요란했습니다.' AS content, 833 AS delay_minutes, 11 AS views
    UNION ALL SELECT 388 AS race, '높이부터' AS nickname, '금수산 첫 원정 후기' AS title, '13킬로 신청하길 잘했어요. 산에서는 거리보다 높이를 먼저 보라는 선배 말이 이제야 이해됩니다.' AS content, 8136 AS delay_minutes, 72 AS views
    UNION ALL SELECT 388 AS race, '커피산행' AS nickname, '제천에서 함께한 산친구' AS title, '뒤에서 스틱 소리 들리면 옆으로 비켜 주다 몇 번 마주친 분과 나중엔 같이 왔어요. 내려와서 시원한 커피도 한 잔 했습니다.' AS content, 3919 AS delay_minutes, 133 AS views
    -- 대회 389 · 후기 7개
    UNION ALL SELECT 389 AS race, '단양마늘' AS nickname, '달빛 아래 엄마랑 5K' AS title, '생태체육공원에서 해 지는 거 보면서 기다렸어요. 걷는 동안 엄마가 어릴 때 살던 단양 얘길 많이 해 주셨습니다.' AS content, 1055 AS delay_minutes, 126 AS views
    UNION ALL SELECT 389 AS race, '별보는토끼' AS nickname, '단양 10km 야간 사진 팁' AS title, '폰 야간모드 켜 놓고 달리는 친구 찍었더니 투명인간이 됐어요. 결국 끝나고 멈춰 서서 달리는 척 다시 찍었습니다.' AS content, 8392 AS delay_minutes, 3 AS views
    UNION ALL SELECT 389 AS race, '마늘한조각' AS nickname, '단양에서 밤에 달린 이유' AS title, '낮에 관광하고 저녁에 5키로라 일정이 딱 맞았어요. 다만 마늘빵은 한 개만 먹고 뛸걸 그랬습니다.' AS content, 11222 AS delay_minutes, 15 AS views
    UNION ALL SELECT 389 AS race, '야간밝기' AS nickname, '달빛레이스와 휴대폰 밝기' AS title, '사진 찍다 화면이 너무 밝아서 깜짝 놀랐어요. 불빛 줄이고 나니 강가 풍경이 다시 눈에 들어왔습니다.' AS content, 7005 AS delay_minutes, 76 AS views
    UNION ALL SELECT 389 AS race, '긴불빛' AS nickname, '단양 야간 10km 최고 구간' AS title, '고개 들었을 때 다 같이 움직이는 불빛이 길게 이어져 있던 순간이요. 그 장면 하나로 먼 길 온 보람 있었습니다.' AS content, 2788 AS delay_minutes, 137 AS views
    UNION ALL SELECT 389 AS race, '세번만더' AS nickname, '생태체육공원 잔디에 앉아' AS title, '끝나고 신발 벗고 앉으니 저녁 바람이 선선했어요. 일행이 일어나자고 세 번 말할 때까지 버텼습니다.' AS content, 9196 AS delay_minutes, 19 AS views
    UNION ALL SELECT 389 AS race, '걸음수왕' AS nickname, '달 보러 갔다가 별까지' AS title, '딸과 천천히 걷다 중간중간 하늘 보면서 별자리 찾았어요. 시계는 안 켰는데 아이가 걸음 수를 기록해 놨네요.' AS content, 4979 AS delay_minutes, 80 AS views
    -- 대회 403 · 후기 3개
    UNION ALL SELECT 403 AS race, '무심천자전거' AS nickname, '오늘은 두 발로 무심천' AS title, '평소에 자전거로 다니는 구간을 10km 뛰어 봤습니다. 어쩐지 자꾸 자전거 속도계 보듯 손목을 보게 되네요.' AS content, 1329 AS delay_minutes, 44 AS views
    UNION ALL SELECT 403 AS race, '청주한씨' AS nickname, '5킬로 뛰고 가족 모임' AS title, '본가 내려가는 김에 신청했는데 식구들이 다 보러 나왔어요. 아버지가 제 기록을 가족 단톡에 저보다 먼저 올리셨습니다.' AS content, 7791 AS delay_minutes, 85 AS views
    UNION ALL SELECT 403 AS race, '어깨내리기' AS nickname, '청주에서 동생한테 배운 것' AS title, '무심천에서 동생이 자꾸 어깨 힘 빼라고 하길래 나중에 사진 보니 진짜 귀에 붙어 있더군요. 인정합니다.' AS content, 762 AS delay_minutes, 141 AS views
) AS r
JOIN marathons m ON m.id = r.race
LEFT JOIN board_posts b ON b.marathon_id = m.id AND b.member_id IS NULL
    AND b.author_name = r.nickname AND b.title = r.title
WHERE b.post_id IS NULL
  AND TIMESTAMPADD(MINUTE, r.delay_minutes, DATE_ADD(m.end_date, INTERVAL 1 DAY)) <= CURRENT_TIMESTAMP;
SET @added_reviews = ROW_COUNT();
COMMIT;
SELECT @added_reviews AS added_reviews;
