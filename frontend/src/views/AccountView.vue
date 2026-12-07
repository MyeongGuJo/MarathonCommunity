<script setup>
import { ref } from 'vue'
import { useRoute, useRouter, RouterLink } from 'vue-router'
import { authState, memberRequest } from '../services/api'

const route = useRoute()
const router = useRouter()
const mode = ref('login')
const busy = ref(false)
const errorMessage = ref('')
const successMessage = ref('')
const form = ref({ name: '', email: '', password: '' })

async function submit() {
  errorMessage.value = ''
  successMessage.value = ''
  busy.value = true
  try {
    if (mode.value === 'login') {
      await memberRequest('login', { email: form.value.email, password: form.value.password })
    } else {
      await memberRequest('signup', {
        name: form.value.name,
        email: form.value.email,
        password: form.value.password,
      })
    }
    successMessage.value = '로그인되었습니다.'
    const destination = typeof route.query.redirect === 'string' ? route.query.redirect : '/community'
    await router.replace(destination)
  } catch (error) {
    errorMessage.value = error.message
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <section class="account-page content-width">
    <div class="account-intro">
      <p class="eyebrow eyebrow-light">JOIN THE COMMUNITY</p>
      <h1>당신의 다음 러닝,<br /><em>마라토너와 함께.</em></h1>
      <p>기존 계정으로 로그인하거나 새 계정을 만들어 러너들의 이야기에 참여하세요.</p>
      <div class="account-benefits">
        <div><span>01</span><p>지역별 러닝 정보와 대회 후기</p></div>
        <div><span>02</span><p>러너들과 경험과 노하우 공유</p></div>
        <div><span>03</span><p>내 게시글을 직접 관리</p></div>
      </div>
    </div>
    <div v-if="authState.member" class="account-panel signed-in-panel">
      <span class="signed-in-check">✓</span>
      <h2>{{ authState.member.name }}님, 환영합니다.</h2>
      <p>커뮤니티에서 다른 러너들의 이야기를 확인해 보세요.</p>
      <RouterLink class="button button-dark button-large" to="/community">커뮤니티로 이동 ↗</RouterLink>
    </div>
    <div v-else class="account-panel">
      <div class="account-tabs">
        <button :class="{ active: mode === 'login' }" @click="mode = 'login'; errorMessage = ''">로그인</button>
        <button :class="{ active: mode === 'signup' }" @click="mode = 'signup'; errorMessage = ''">회원가입</button>
      </div>
      <form class="account-form" @submit.prevent="submit">
        <p class="form-eyebrow">{{ mode === 'login' ? 'WELCOME BACK' : 'START YOUR RUN' }}</p>
        <h2>{{ mode === 'login' ? '다시 만나 반갑습니다.' : '마라토너에 합류하세요.' }}</h2>
        <label v-if="mode === 'signup'" for="accountName">이름</label>
        <input v-if="mode === 'signup'" id="accountName" v-model.trim="form.name" type="text" placeholder="이름" autocomplete="name" required maxlength="50" />
        <label for="accountEmail">이메일</label>
        <input id="accountEmail" v-model.trim="form.email" type="email" placeholder="name@example.com" autocomplete="email" required />
        <label for="accountPassword">비밀번호</label>
        <input id="accountPassword" v-model="form.password" type="password" :placeholder="mode === 'signup' ? '8자 이상, 영문·숫자 포함' : '비밀번호'" :autocomplete="mode === 'signup' ? 'new-password' : 'current-password'" required />
        <button class="button button-accent button-full button-large" type="submit" :disabled="busy">{{ busy ? '처리 중...' : mode === 'login' ? '로그인' : '가입하고 시작하기' }}</button>
        <p v-if="errorMessage" class="form-error" role="alert">{{ errorMessage }}</p>
        <p v-if="successMessage" class="form-success" role="status">{{ successMessage }}</p>
      </form>
      <p class="account-system-note">기존 Spring 회원 API와 세션을 그대로 사용합니다.</p>
    </div>
  </section>
</template>
