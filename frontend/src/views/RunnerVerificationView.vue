<script setup>
import { computed, onBeforeUnmount, ref, watch } from 'vue'
import { RouterLink, useRoute } from 'vue-router'
import MarathonVerificationBox from '../components/MarathonVerificationBox.vue'
import VerifiedBadge from '../components/VerifiedBadge.vue'
import { authState, marathonOptionsRequest } from '../services/api'
import { deleteMyMarathonVerification, fetchMemberVerifications } from '../services/verificationApi'

const route = useRoute()
const previousTitle = document.title

const profile = ref(null)
const loading = ref(true)
const notFound = ref(false)
const errorMessage = ref('')

const marathonOptions = ref([])
const optionsLoaded = ref(false)
const selectedMarathonId = ref(null)
const deletingMarathonId = ref(null)

const isSelf = computed(
  () => Boolean(authState.member && profile.value && Number(authState.member.id) === Number(profile.value.memberId)),
)

const selectedMarathon = computed(
  () => marathonOptions.value.find((item) => Number(item.marathonId) === Number(selectedMarathonId.value)) || null,
)

function formatDate(value) {
  if (!value) return ''
  const date = typeof value === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(value)
    ? new Date(`${value}T00:00:00`)
    : new Date(value)
  if (Number.isNaN(date.getTime())) return String(value)
  return date.toLocaleDateString('ko-KR')
}

async function loadOptionsIfNeeded() {
  if (!isSelf.value || optionsLoaded.value) return
  try {
    const list = await marathonOptionsRequest()
    marathonOptions.value = Array.isArray(list) ? list : []
    optionsLoaded.value = true
  } catch {
    // 옵션 조회 실패 시에도 기존 인증 목록은 그대로 노출한다.
  }
}

async function loadProfile() {
  const rawId = String(route.params.memberId || '').trim()
  loading.value = true
  notFound.value = false
  errorMessage.value = ''

  if (!/^\d+$/.test(rawId) || Number(rawId) <= 0) {
    loading.value = false
    notFound.value = true
    document.title = '러너를 찾을 수 없습니다 · 런슐랭'
    return
  }

  try {
    const data = await fetchMemberVerifications(rawId)
    profile.value = data
    document.title = `${data.memberName}님의 참여 인증 · 런슐랭`
    await loadOptionsIfNeeded()
  } catch (error) {
    if (error.status === 404) {
      notFound.value = true
      document.title = '러너를 찾을 수 없습니다 · 런슐랭'
    } else {
      errorMessage.value = error.message || '참여 인증 정보를 불러오지 못했습니다.'
    }
  } finally {
    loading.value = false
  }
}

async function removeVerification(marathonId) {
  if (!window.confirm('이 대회의 참여 인증 내역을 삭제하시겠습니까?')) return
  deletingMarathonId.value = marathonId
  try {
    await deleteMyMarathonVerification(marathonId)
    await loadProfile()
  } catch (error) {
    window.alert(error.message || '인증 삭제에 실패했습니다.')
  } finally {
    deletingMarathonId.value = null
  }
}

watch(() => [route.params.memberId, authState.member?.id], loadProfile, { immediate: true })

onBeforeUnmount(() => {
  document.title = previousTitle
})
</script>

<template>
  <div class="bar">
    <b>러너 참여 인증</b>
    <RouterLink to="/community">여행기 목록 ↗</RouterLink>
  </div>

  <div v-if="loading" class="state-box" aria-live="polite">
    <h2>참여 인증 기록을 불러오고 있습니다</h2>
  </div>

  <div v-else-if="notFound" class="state-box" aria-live="polite">
    <span class="label">404 · NOT FOUND</span>
    <h2>해당 러너 정보를 찾을 수 없습니다</h2>
    <div class="buttons" style="justify-content: center">
      <RouterLink class="btn primary" to="/community">여행기 목록으로</RouterLink>
    </div>
  </div>

  <div v-else-if="errorMessage" class="state-box" aria-live="polite">
    <h2>참여 인증 기록을 불러오지 못했습니다</h2>
    <p>{{ errorMessage }}</p>
    <div class="buttons" style="justify-content: center">
      <button type="button" class="btn primary" @click="loadProfile">다시 시도</button>
    </div>
  </div>

  <article v-else-if="profile">
    <span class="label">RUNNER’S PASSPORT</span>
    <h1>
      {{ profile.memberName }}님의 참여 인증
      <VerifiedBadge v-if="profile.verifiedCount > 0" />
    </h1>
    <small>
      {{ profile.region || '지역 미설정' }} · 인증 완료 {{ profile.verifiedCount.toLocaleString('ko-KR') }}개 대회
    </small>

    <section v-if="isSelf" class="self-verify-panel">
      <h2>새 대회 기록증 인증하기</h2>
      <label for="verifyMarathonSelect">
        대회 선택
        <select id="verifyMarathonSelect" v-model="selectedMarathonId">
          <option :value="null">인증할 마라톤 대회를 선택해 주세요</option>
          <option
            v-for="marathon in marathonOptions"
            :key="marathon.marathonId"
            :value="marathon.marathonId"
          >
            {{ marathon.name }} · {{ formatDate(marathon.eventDate) || '일정 미정' }}
          </option>
        </select>
      </label>

      <MarathonVerificationBox
        v-if="selectedMarathon"
        :marathon-id="selectedMarathon.marathonId"
        :marathon-name="selectedMarathon.name"
        @verified="loadProfile"
      />
    </section>

    <section class="verified-list-section">
      <h2>인증된 마라톤 ({{ profile.verifiedCount.toLocaleString('ko-KR') }})</h2>

      <div v-if="profile.verifications.length === 0" class="state-box">
        <p>아직 기록증으로 인증된 마라톤 대회가 없습니다.</p>
      </div>

      <div v-else class="block">
        <div
          v-for="item in profile.verifications"
          :key="item.id"
          class="line verification-row"
        >
          <div>
            <strong>
              <RouterLink :to="`/marathons/${item.marathonId}`">{{ item.marathonName }}</RouterLink>
              <VerifiedBadge />
            </strong>
            <small>
              <template v-if="item.marathonStartDate">{{ formatDate(item.marathonStartDate) }} · </template>
              <template v-if="item.marathonRegion">{{ item.marathonRegion }} · </template>
              <template v-if="item.courseType">{{ item.courseType }} · </template>
              <template v-if="item.finishTime">기록 {{ item.finishTime }} · </template>
              {{ formatDate(item.verifiedAt) }} 인증
            </small>
          </div>
          <div class="row-actions">
            <RouterLink class="btn" :to="`/marathons/${item.marathonId}`">대회 보기</RouterLink>
            <button
              v-if="isSelf"
              type="button"
              class="btn btn-danger"
              :disabled="deletingMarathonId === item.marathonId"
              @click="removeVerification(item.marathonId)"
            >
              {{ deletingMarathonId === item.marathonId ? '삭제 중...' : '삭제' }}
            </button>
          </div>
        </div>
      </div>
    </section>
  </article>
</template>

<style scoped>
.self-verify-panel {
  margin-top: 24px;
  padding-top: 18px;
  border-top: 1px solid var(--line);
}

.self-verify-panel label > select {
  margin-top: 6px;
}

.verified-list-section {
  margin-top: 28px;
}

.verification-row {
  align-items: center;
  gap: 12px;
}

.row-actions {
  display: flex;
  gap: 8px;
  flex-shrink: 0;
}
</style>
