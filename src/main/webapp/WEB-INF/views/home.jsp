<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>EnjoyTrip - 국내 여행 탐색</title>

    <style>
        * {
            box-sizing: border-box;
        }

        body {
            margin: 0;
            font-family: "Malgun Gothic", sans-serif;
            color: #263238;
            background: #f7f9fc;
        }

        button, input, select {
            font: inherit;
        }

        button {
            cursor: pointer;
        }

        header {
            height: 68px;
            background: white;
            border-bottom: 1px solid #e5e9ef;
        }

        .nav {
            max-width: 1100px;
            height: 100%;
            margin: auto;
            padding: 0 20px;
            display: flex;
            align-items: center;
            justify-content: space-between;
        }

        .logo {
            font-size: 23px;
            font-weight: 800;
            color: #2563eb;
            text-decoration: none;
        }

        .nav-right {
            display: flex;
            align-items: center;
            gap: 12px;
        }

        .nav-right button {
            border: 0;
            background: transparent;
            padding: 9px 12px;
        }

        .container {
            max-width: 1100px;
            margin: auto;
            padding: 0 20px;
        }

        .hero {
            padding: 85px 20px;
            background: #eaf1ff;
            text-align: center;
        }

        .hero h1 {
            font-size: 38px;
            line-height: 1.4;
            margin: 0 0 18px;
            color: #172554;
        }

        .hero p {
            color: #64748b;
            line-height: 1.8;
            margin-bottom: 28px;
        }

        .primary {
            background: #2563eb;
            color: white;
            border: none;
            border-radius: 7px;
            padding: 12px 22px;
        }

        .primary:hover {
            background: #1d4ed8;
        }

        .hero-actions {
            display: flex;
            justify-content: center;
            flex-wrap: wrap;
            gap: 10px;
        }

        .hero-actions a {
            display: inline-block;
            text-decoration: none;
        }

        .chat-link {
            padding: 11px 21px;
            border: 1px solid #b6caf3;
            border-radius: 7px;
            color: #244ca0;
            background: white;
        }

        .chat-link:hover {
            border-color: #2563eb;
        }

        section {
            padding: 55px 0;
        }

        .section-title {
            margin-bottom: 25px;
        }

        .section-title h2 {
            font-size: 25px;
            margin-bottom: 8px;
        }

        .section-title p {
            color: #64748b;
        }

        .search-box {
            display: flex;
            flex-wrap: wrap;
            gap: 12px;
            padding: 22px;
            background: white;
            border: 1px solid #e5e9ef;
            border-radius: 12px;
        }

        .search-box select {
            flex: 1;
            min-width: 180px;
            padding: 12px;
            border: 1px solid #dce2eb;
            border-radius: 7px;
            background: white;
        }

        .search-box button {
            min-width: 120px;
        }

        .result-info {
            margin: 25px 0 15px;
            color: #64748b;
        }

        .result-list {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(240px, 1fr));
            gap: 20px;
        }

        .travel-card {
            background: white;
            border: 1px solid #e5e9ef;
            border-radius: 12px;
            overflow: hidden;
        }

        .travel-card img {
            width: 100%;
            height: 170px;
            object-fit: cover;
            background: #e2e8f0;
        }

        .travel-card-content {
            padding: 17px;
        }

        .travel-card h3 {
            margin: 0 0 10px;
            font-size: 17px;
        }

        .travel-card p {
            margin: 0;
            color: #64748b;
            font-size: 13px;
            line-height: 1.6;
        }

        .account-box {
            max-width: 600px;
            margin: auto;
            padding: 25px;
            background: white;
            border: 1px solid #e5e9ef;
            border-radius: 12px;
        }

        .account-forms {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 25px;
        }

        .account-forms h3 {
            margin-top: 0;
        }

        .account-forms input {
            width: 100%;
            padding: 11px;
            margin-bottom: 10px;
            border: 1px solid #dce2eb;
            border-radius: 6px;
        }

        .account-forms button {
            width: 100%;
        }

        .message {
            margin-top: 12px;
            font-size: 13px;
            color: #dc2626;
        }

        footer {
            padding: 25px;
            text-align: center;
            background: #1e293b;
            color: white;
            font-size: 13px;
        }

        @media (max-width: 600px) {
            .hero {
                padding: 60px 15px;
            }

            .hero h1 {
                font-size: 28px;
            }

            .account-forms {
                grid-template-columns: 1fr;
            }
        }
    </style>
</head>

<body>

<header>
    <nav class="nav">
        <a href="/" class="logo">EnjoyTrip</a>

        <div class="nav-right">
            <span id="memberName">비회원</span>
            <button id="logoutButton" hidden>로그아웃</button>
            <a href="#account" id="accountLink">로그인</a>
        </div>
    </nav>
</header>

<main>

    <!-- 메인 소개 -->
    <div class="hero">
        <h1>
            대한민국의 여행지를<br>
            쉽고 편하게 찾아보세요.
        </h1>

        <p>
            지역과 여행 테마를 선택하고<br>
            나에게 맞는 국내 여행지를 발견해 보세요.
        </p>

        <div class="hero-actions">
            <a class="primary" href="#explore">여행지 탐색하기</a>
            <a class="chat-link" href="${pageContext.request.contextPath}/ai-chat.html">AI 여행 채팅</a>
        </div>
    </div>

    <!-- 여행지 검색 -->
    <section id="explore">
        <div class="container">

            <div class="section-title">
                <h2>여행지 탐색</h2>
                <p>원하는 지역과 여행 유형을 선택하세요.</p>
            </div>

            <form class="search-box" id="searchForm">

                <select id="regionSelect">
                    <option value="">전국</option>
                    <option value="11">서울</option>
                    <option value="26">부산</option>
                    <option value="27">대구</option>
                    <option value="28">인천</option>
                    <option value="29">광주</option>
                    <option value="30">대전</option>
                    <option value="31">울산</option>
                    <option value="36">세종</option>
                    <option value="41">경기</option>
                    <option value="42">강원</option>
                    <option value="43">충북</option>
                    <option value="44">충남</option>
                    <option value="45">전북</option>
                    <option value="46">전남</option>
                    <option value="47">경북</option>
                    <option value="48">경남</option>
                    <option value="50">제주</option>
                </select>

                <select id="typeSelect">
                    <option value="">전체 테마</option>
                    <option value="12">관광지</option>
                    <option value="32">숙박</option>
                    <option value="39">음식점</option>
                    <option value="14">문화시설</option>
                    <option value="15">공연·축제</option>
                    <option value="25">여행코스</option>
                    <option value="38">쇼핑</option>
                </select>

                <button type="submit" class="primary">
                    검색하기
                </button>

            </form>

            <div class="result-info" id="resultInfo">
                여행지를 검색해 주세요.
            </div>

            <div class="result-list" id="resultList"></div>

        </div>
    </section>

    <!-- 회원 관리 -->
    <section id="account">
        <div class="container">

            <div class="section-title">
                <h2>회원 서비스</h2>
                <p>EnjoyTrip 회원으로 가입하고 여행을 시작하세요.</p>
            </div>

            <div class="account-box" id="accountBox">

                <div class="account-forms">

                    <form id="loginForm">
                        <h3>로그인</h3>

                        <input
                            type="email"
                            id="loginEmail"
                            placeholder="이메일"
                            required
                        >

                        <input
                            type="password"
                            id="loginPassword"
                            placeholder="비밀번호"
                            required
                        >

                        <button type="submit" class="primary">
                            로그인
                        </button>

                        <p class="message" id="loginMessage"></p>
                    </form>

                    <form id="signupForm">
                        <h3>회원가입</h3>

                        <input
                            type="text"
                            id="signupName"
                            placeholder="이름"
                            required
                        >

                        <input
                            type="email"
                            id="signupEmail"
                            placeholder="이메일"
                            required
                        >

                        <input
                            type="password"
                            id="signupPassword"
                            placeholder="비밀번호"
                            required
                        >

                        <button type="submit" class="primary">
                            가입하기
                        </button>

                        <p class="message" id="signupMessage"></p>
                    </form>

                </div>

            </div>

        </div>
    </section>

</main>

<footer>
    EnjoyTrip · 대한민국 국내 여행 탐색 서비스
</footer>

<script>
    const contextPath = '${pageContext.request.contextPath}';

    let csrfToken = null;
    let currentMember = null;

    // 세션 확인
    async function loadSession() {
        const response = await fetch(
            contextPath + '/api/members/session'
        );

        const data = await response.json();

        csrfToken = data.csrf;
        currentMember = data.member;

        document.getElementById('memberName').textContent =
            currentMember ? currentMember.name + '님' : '비회원';

        document.getElementById('logoutButton').hidden =
            !currentMember;

        document.getElementById('accountBox').hidden =
            !!currentMember;
    }

    // 회원 API 요청
    async function memberRequest(path, values = {}) {
        const response = await fetch(
            contextPath + '/api/members/' + path,
            {
                method: 'POST',
                credentials: 'same-origin',
                headers: {
                    'Content-Type': 'application/x-www-form-urlencoded',
                    'X-CSRF-Token': csrfToken
                },
                body: new URLSearchParams(values)
            }
        );

        const data = await response.json();

        if (!response.ok) {
            throw new Error(data.message || '요청에 실패했습니다.');
        }

        return data;
    }

    // 로그인
    document.getElementById('loginForm').addEventListener(
        'submit', async (event) => {

            event.preventDefault();

            try {
                await memberRequest('login', {
                    email: document.getElementById('loginEmail').value,
                    password: document.getElementById('loginPassword').value
                });

                await loadSession();

                alert('로그인되었습니다.');

            } catch (error) {
                document.getElementById('loginMessage').textContent =
                    error.message;
            }
        }
    );

    // 회원가입
    document.getElementById('signupForm').addEventListener(
        'submit', async (event) => {

            event.preventDefault();

            try {
                await memberRequest('signup', {
                    email: document.getElementById('signupEmail').value,
                    name: document.getElementById('signupName').value,
                    password: document.getElementById('signupPassword').value
                });

                await loadSession();

                alert('회원가입이 완료되었습니다.');

            } catch (error) {
                document.getElementById('signupMessage').textContent =
                    error.message;
            }
        }
    );

    // 로그아웃
    document.getElementById('logoutButton').addEventListener(
        'click', async () => {

            try {
                await memberRequest('logout');
                await loadSession();

                alert('로그아웃되었습니다.');

            } catch (error) {
                alert(error.message);
            }
        }
    );

    // 관광지 검색
    document.getElementById('searchForm').addEventListener(
        'submit', async (event) => {

            event.preventDefault();

            const region = document.getElementById('regionSelect').value;
            const type = document.getElementById('typeSelect').value;

            const params = new URLSearchParams({
                numOfRows: 12,
                pageNo: 1
            });

            if (region) params.set('lDongRegnCd', region);
            if (type) params.set('contentTypeId', type);

            const resultList = document.getElementById('resultList');
            const resultInfo = document.getElementById('resultInfo');

            resultInfo.textContent = '검색 중입니다...';
            resultList.replaceChildren();

            try {
                const response = await fetch(
                    contextPath + '/api/tour/areaBasedList2?' + params
                );

                if (!response.ok) {
                    throw new Error('여행지 정보를 가져오지 못했습니다.');
                }

                const data = await response.json();

                const items =
                    data?.response?.body?.items?.item ??
                    data?.body?.items?.item ??
                    [];

                const list = Array.isArray(items) ? items : [items];

                resultInfo.textContent =
                    '검색 결과 ' + list.length + '건';

                list.forEach(item => {
                    const card = document.createElement('article');
                    card.className = 'travel-card';

                    const image = document.createElement('img');
                    image.src = item.firstimage || '';
                    image.alt = item.title || '여행지 이미지';

                    const content = document.createElement('div');
                    content.className = 'travel-card-content';

                    const title = document.createElement('h3');
                    title.textContent = item.title || '이름 없는 여행지';

                    const address = document.createElement('p');
                    address.textContent = item.addr1 || '주소 정보 없음';

                    content.append(title, address);
                    card.append(image, content);
                    resultList.append(card);
                });

                if (list.length === 0) {
                    resultInfo.textContent = '검색 결과가 없습니다.';
                }

            } catch (error) {
                resultInfo.textContent = error.message;
            }
        }
    );

    // 초기화
    loadSession().catch(error => {
        console.error('세션 확인 실패:', error);
    });
</script>

</body>
</html>
