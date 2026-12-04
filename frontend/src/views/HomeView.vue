<template>
  <main>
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
</template>

<script setup>
import { onMounted, ref } from 'vue';
import { ssafyapi } from '../../restapi';

const tours = ref([])
const errorMessage = ref('')
onMounted(async () => {
  try {
    const {data} = await ssafyapi.get('/tour/areaBasedList2', {
      params: {numOfRows: 12, pageNo: 1},
    })
    const items = data?.response?.body?.items?.item;
    tours.value = Array.isArray(items) ? items : items ? [items] : [];
  } catch (error) {
    errorMessage.value = '여행지 목록을 불러오지 못했습니다.'
    console.error(error)
  }
})
</script>
<style scoped>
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