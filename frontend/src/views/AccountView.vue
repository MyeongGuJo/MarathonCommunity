<script setup>
import { computed, ref, watch } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import RunningPreferences from '../components/RunningPreferences.vue'
import { memberRequest } from '../services/api'

const route = useRoute()
const router = useRouter()

const isSignup = computed(() => route.path === '/signup')
const actionLabel = computed(() => (isSignup.value ? '회원가입' : '로그인'))
const busy = ref(false)
const errorMessage = ref('')
const form = ref({ name: '', email: '', password: '' })

const tasteStep = ref(false)
const preferences = ref({})
watch(isSignup, () => {
  errorMessage.value = ''
  tasteStep.value = false
  preferences.value = {}
  form.value = { name: '', email: '', password: '' }
}, { immediate: true })

function choose(key, value) {
  preferences.value[key] = value
}

function preferenceValues() {
  return Object.fromEntries(Object.entries(preferences.value).filter(([, value]) => value != null))
}

async function submit(skip = false) {
  if (busy.value) return
  errorMessage.value = ''
  if (isSignup.value && !tasteStep.value) {
    tasteStep.value = true
    return
  }
  busy.value = true
  try {
    if (isSignup.value) {
      await memberRequest('signup', {
        ...form.value,
        ...(skip ? {} : preferenceValues()),
      })
    } else {
      await memberRequest('login', {
        email: form.value.email,
        password: form.value.password,
      })
    }
    const destination = typeof route.query.redirect === 'string' ? route.query.redirect : '/'
    await router.replace(destination)
  } catch (error) {
    errorMessage.value = error.message
    if (isSignup.value) tasteStep.value = false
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

    <form v-if="tasteStep" class="taste" @submit.prevent="submit()">
      <span class="caption">02 / Running Preferences</span>
      <h1 id="account-title">러닝 취향</h1>
      <p class="hint">{{ form.name }}님, 어떤 대회를 달리고 싶으세요?</p>
      <RunningPreferences :preferences="preferences" :disabled="busy" @choose="choose" />
      <p class="hint">모두 선택 사항이에요. 가입 후 러너 여권에서 바꿀 수 있어요.</p>
      <button class="btn primary" type="submit" :disabled="busy">
        {{ busy ? '저장 중…' : '가입 완료하기' }}
      </button>
      <div class="switcher">
        <button type="button" :disabled="busy" @click="tasteStep = false">← 이전</button>
        <button type="button" :disabled="busy" @click="submit(true)">건너뛰고 가입</button>
      </div>
      <p v-if="errorMessage" class="form-error" role="alert">{{ errorMessage }}</p>
    </form>

    <form v-else @submit.prevent="submit()">
      <span class="caption">{{ isSignup ? '01 / Runner’s Passport' : 'Runner’s Passport' }}</span>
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
            :minlength="isSignup ? 8 : undefined"
            :maxlength="isSignup ? 128 : undefined"
            :pattern="isSignup ? '(?=.*[A-Za-z])(?=.*[0-9]).*' : undefined"
            required
            :autocomplete="isSignup ? 'new-password' : 'current-password'"
            :placeholder="isSignup ? '8자 이상, 영문·숫자 포함' : '비밀번호 입력'"
          />
        </label>
      </div>

      <p v-if="errorMessage" class="form-error" role="alert">{{ errorMessage }}</p>

      <button class="btn primary" type="submit" :disabled="busy">
        {{ busy ? '처리 중...' : isSignup ? '다음 · 러닝 취향 고르기 →' : actionLabel }}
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
.taste h1 { margin-bottom: 6px; }
.taste .hint { font-size: 13px; color: var(--muted); margin: 0; overflow-wrap: anywhere; }
.taste .primary { margin: 18px 0 0; }

.taste .switcher {
  margin-top: 24px;
  gap: 12px 32px;
}
</style>
