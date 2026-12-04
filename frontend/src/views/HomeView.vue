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
            <RouterLink class="primary" :to="{name: 'search'}">여행지 탐색하기</RouterLink>
            <RouterLink class="chat-link" :to="{name: 'ai-chat'}">AI 여행 채팅</RouterLink>
            </div>
    </div>

    <RouterView/>
    <!-- 회원 관리 -->
    <section id="account">
        <div class="container">

            <div class="section-title">
                <h2>회원 서비스</h2>
                <p>EnjoyTrip 회원으로 가입하고 여행을 시작하세요.</p>
            </div>

            <div class="account-box" id="accountBox" v-if="!currentMember">

                <div class="account-forms">

                    <form id="loginForm" @submit.prevent="handleLogin">
                        <h3>로그인</h3>

                        <input
                            type="email"
                            id="loginEmail"
                            v-model="loginEmail"
                            placeholder="이메일"
                            required
                        >

                        <input
                            type="password"
                            id="loginPassword"
                            v-model="loginPassword"
                            placeholder="비밀번호"
                            required
                        >

                        <button type="submit" class="primary" :disabled="isSubmitting">
                            로그인
                        </button>

                        <p class="message" id="loginMessage">{{ loginMessage }}</p>
                    </form>

                    <form id="signupForm" @submit.prevent="handleSignup">
                        <h3>회원가입</h3>

                        <input
                            type="text"
                            id="signupName"
                            v-model="signupName"
                            placeholder="이름"
                            required
                        >

                        <input
                            type="email"
                            id="signupEmail"
                            v-model="signupEmail"
                            placeholder="이메일"
                            required
                        >

                        <input
                            type="password"
                            id="signupPassword"
                            v-model="signupPassword"
                            placeholder="비밀번호"
                            required
                        >

                        <button type="submit" class="primary" :disabled="isSubmitting">
                            가입하기
                        </button>

                        <p class="message" id="signupMessage">{{ signupMessage }}</p>
                    </form>

                </div>

            </div>

            <div class="account-box account-status" v-else>
                <p><strong>{{ currentMember.name }}님</strong>으로 로그인되어 있습니다.</p>
                <button type="button" class="primary" @click="handleLogout" :disabled="isSubmitting">
                    로그아웃
                </button>
            </div>

        </div>
    </section>

</main>
</template>

<script setup>
import { onMounted, ref } from 'vue';
import { ssafyapi } from '../../restapi';
import { useMember } from '@/composables/useMember';

const { currentMember, loadSession, login, signup, logout } = useMember();

const tours = ref([]);
const errorMessage = ref('');

const loginEmail = ref('');
const loginPassword = ref('');
const loginMessage = ref('');

const signupName = ref('');
const signupEmail = ref('');
const signupPassword = ref('');
const signupMessage = ref('');

const isSubmitting = ref(false);

async function handleLogin() {
    loginMessage.value = '';
    isSubmitting.value = true;
    try {
        await login(loginEmail.value, loginPassword.value);
        loginEmail.value = '';
        loginPassword.value = '';
        alert('로그인되었습니다.');
    } catch (error) {
        loginMessage.value = error.message;
    } finally {
        isSubmitting.value = false;
    }
}

async function handleSignup() {
    signupMessage.value = '';
    isSubmitting.value = true;
    try {
        await signup(signupName.value, signupEmail.value, signupPassword.value);
        signupName.value = '';
        signupEmail.value = '';
        signupPassword.value = '';
        alert('회원가입이 완료되었습니다.');
    } catch (error) {
        signupMessage.value = error.message;
    } finally {
        isSubmitting.value = false;
    }
}

async function handleLogout() {
    isSubmitting.value = true;
    try {
        await logout();
        alert('로그아웃되었습니다.');
    } catch (error) {
        alert(error.message);
    } finally {
        isSubmitting.value = false;
    }
}

onMounted(async () => {
    loadSession().catch((error) => {
        console.error('세션 확인 실패:', error);
    });
});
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
/* 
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
        } */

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

        .account-status {
            text-align: center;
        }

        .account-status p {
            margin: 0 0 16px;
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