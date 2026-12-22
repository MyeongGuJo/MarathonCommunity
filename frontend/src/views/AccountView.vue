<script setup>
import { computed, ref, watch } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import { authState, memberRequest } from '../services/api'

const route = useRoute()
const router = useRouter()

const isSignup = computed(() => route.path === '/signup')
const actionLabel = computed(() => (isSignup.value ? '회원가입' : '로그인'))
const busy = ref(false)
const errorMessage = ref('')
const successMessage = ref('')
const form = ref({ name: '', email: '', password: '' })

watch(isSignup, () => {
  errorMessage.value = ''
  successMessage.value = ''
})

async function submit() {
  errorMessage.value = ''
  successMessage.value = ''
  busy.value = true
  try {
    if (isSignup.value) {
      await memberRequest('signup', {
        name: form.value.name,
        email: form.value.email,
        password: form.value.password,
      })
    } else {
      await memberRequest('login', {
        email: form.value.email,
        password: form.value.password,
      })
    }
    successMessage.value = '로그인되었습니다.'
    const destination = typeof route.query.redirect === 'string' ? route.query.redirect : '/'
    await router.replace(destination)
  } catch (error) {
    errorMessage.value = error.message
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <section class="identity passport" aria-labelledby="account-title">
    <div class="leather">
      <h2>RUNCHELIN</h2>
      <div class="crest">R</div>
      <span>RUNNER’S PASSPORT</span>
    </div>

    <div v-if="authState.member" class="signed-in-body">
      <span class="caption">Runner’s Passport</span>
      <h1 id="account-title">{{ authState.member.name }}님</h1>
      <p>이미 로그인되어 있습니다. 여행기와 대회 안내를 둘러보세요.</p>
      <div class="buttons">
        <RouterLink class="btn primary" :to="`/runners/${authState.member.id}`">내 참여 인증 관리 ↗</RouterLink>
        <RouterLink class="btn" to="/community">여행기 보러 가기 ↗</RouterLink>
        <RouterLink class="btn" to="/">홈으로</RouterLink>
      </div>
    </div>

    <form v-else @submit.prevent="submit">
      <span class="caption">Runner’s Passport</span>
      <h1 id="account-title">{{ actionLabel }}</h1>
      <div class="fields">
        <label v-if="isSignup">
          닉네임
          <input
            v-model.trim="form.name"
            type="text"
            required
            maxlength="50"
            autocomplete="name"
            placeholder="러너 이름"
          />
        </label>
        <label>
          이메일
          <input
            v-model.trim="form.email"
            type="email"
            required
            autocomplete="email"
            placeholder="runner@example.com"
          />
        </label>
        <label>
          비밀번호
          <input
            v-model="form.password"
            type="password"
            required
            :autocomplete="isSignup ? 'new-password' : 'current-password'"
            :placeholder="isSignup ? '8자 이상, 영문·숫자 포함' : '비밀번호 입력'"
          />
        </label>
      </div>

      <p v-if="errorMessage" class="form-error" role="alert">{{ errorMessage }}</p>
      <p v-if="successMessage" class="form-success" role="status">{{ successMessage }}</p>

      <button class="btn primary" type="submit" :disabled="busy">
        {{ busy ? '처리 중...' : actionLabel }}
      </button>

      <div class="switcher">
        {{ isSignup ? '이미 회원이신가요?' : '런슐랭이 처음이신가요?' }}
        <RouterLink :to="{ path: isSignup ? '/account' : '/signup', query: route.query }">
          {{ isSignup ? '로그인' : '회원가입' }}
        </RouterLink>
      </div>
    </form>
  </section>

</template>

<style scoped>
.signed-in-body {
  padding: 35px clamp(24px, 4vw, 54px);
  align-self: center;
  min-width: 0;
  background: linear-gradient(90deg, #dacfaf, transparent 6%);
}

.signed-in-body .buttons .btn {
  width: 100%;
  margin: 0;
}

@media (max-width: 690px) {
  .signed-in-body {
    background: none;
  }
}
</style>
