<script setup>
import { ref } from 'vue'
import { RouterLink } from 'vue-router'
import RunningPreferences from './RunningPreferences.vue'
import { authState, memberRequest, runningPreferencesRequest } from '../services/api'

const preferences = ref({})
const loading = ref(true)
const failed = ref(false)
const saving = ref(false)
const error = ref('')
const saved = ref(false)

async function load() {
  loading.value = true
  failed.value = false
  error.value = ''
  try {
    preferences.value = await runningPreferencesRequest()
  } catch (e) {
    error.value = e.message
    failed.value = true
  } finally {
    loading.value = false
  }
}
load()

function change(key, value) {
  saved.value = false
  error.value = ''
  if (key) preferences.value[key] = value
  else preferences.value = {}
}

async function save() {
  if (saving.value || failed.value || loading.value) return
  saving.value = true
  error.value = ''
  saved.value = false
  try {
    const values = Object.entries(preferences.value).filter(([, value]) => value != null)
    await memberRequest('preferences', Object.fromEntries(values))
    saved.value = true
  } catch (e) {
    error.value = e.message
  } finally {
    saving.value = false
  }
}
</script>

<template>
  <form class="leaves" @submit.prevent="save">
    <section class="leaf">
      <div class="folio">RUNNER’S PROFILE</div>
      <h2>{{ authState.member.name }}님의 러닝 취향</h2>
      <p>어떤 대회를 달리고 싶으세요? 선택한 취향은 맞춤 추천과 런슐랭 가이드에서 사용할 수 있어요.</p>
      <RouterLink to="/picks">맞춤 추천 보러 가기 ↗</RouterLink>
      <RouterLink to="/ai-chat">런슐랭 가이드에게 물어보기 ↗</RouterLink>
    </section>
    <section class="leaf">
      <div class="folio">러닝 취향 설정</div>
      <p v-if="loading" role="status">저장한 취향을 불러오고 있어요.</p>
      <button v-else-if="failed" class="btn" type="button" @click="load">다시 시도</button>
      <template v-else>
        <RunningPreferences :preferences="preferences" :disabled="saving" @choose="change" />
        <p role="status" class="feedback" :class="{ saved }">
          {{ saved ? '러닝 취향을 저장했어요.' : '선택한 항목을 다시 누르면 해제돼요.' }}
        </p>
        <div class="switcher">
          <button type="button" :disabled="saving" @click="change()">선택 초기화</button>
          <button class="btn primary" type="submit" :disabled="saving">{{ saving ? '저장 중…' : '러닝 취향 저장' }}</button>
        </div>
      </template>
      <p v-if="error" class="form-error" role="alert">{{ error }}</p>
    </section>
  </form>
</template>

<style scoped>
h2 { margin-top: 36px; overflow-wrap: anywhere; }
p { margin: 18px 0; }
a { display: block; color: var(--red); margin-top: 14px; font-weight: bold; }
.switcher { display: flex; justify-content: space-between; flex-wrap: wrap; gap: 10px; }
.switcher .primary { color: #fff; border-color: var(--red); }
.feedback { font-size: 14px; margin: 12px 0; }
.feedback.saved { color: var(--pine); font-weight: bold; }
.leaf :deep(.preferences) { gap: 18px; margin: 18px 0 12px; }
.leaf :deep(.pair label) { margin: 0; }
</style>
