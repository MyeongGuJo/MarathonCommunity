<script setup>
import { computed, onBeforeUnmount, ref, watch } from 'vue'
import { RouterLink, useRoute } from 'vue-router'
import VerifiedBadge from './VerifiedBadge.vue'
import { authState } from '../services/api'
import { fetchMyMarathonVerification, uploadMarathonCertificate } from '../services/verificationApi'

const props = defineProps({
  marathonId: {
    type: [Number, String],
    required: true,
  },
  marathonName: {
    type: String,
    default: '',
  },
})

const emit = defineEmits(['verified'])
const route = useRoute()

const loading = ref(false)
const uploading = ref(false)
const verified = ref(false)
const verification = ref(null)
const selectedFile = ref(null)
const fileInput = ref(null)
const errorMessage = ref('')
const successMessage = ref('')

let requestSeq = 0

const isLoggedIn = computed(() => Boolean(authState.member))
const loginRedirect = computed(() => ({
  path: '/account',
  query: { redirect: route.fullPath },
}))

function formatDate(value) {
  if (!value) return ''
  const date = new Date(value)
  if (Number.isNaN(date.getTime())) return ''
  return date.toLocaleDateString('ko-KR')
}

async function loadStatus() {
  const seq = ++requestSeq
  const id = Number(props.marathonId)
  uploading.value = false
  verified.value = false
  verification.value = null
  errorMessage.value = ''
  successMessage.value = ''
  selectedFile.value = null
  if (fileInput.value) fileInput.value.value = ''

  if (!Number.isInteger(id) || id <= 0) {
    loading.value = false
    return
  }

  loading.value = true
  try {
    const data = await fetchMyMarathonVerification(id)
    if (seq !== requestSeq) return
    verified.value = Boolean(data.verified)
    verification.value = data.verification || null
  } catch (error) {
    if (seq !== requestSeq) return
    verified.value = false
    verification.value = null
    errorMessage.value = error.message || '참여 인증 상태를 확인하지 못했습니다.'
  } finally {
    if (seq === requestSeq) {
      loading.value = false
    }
  }
}

function handleFileChange(event) {
  errorMessage.value = ''
  successMessage.value = ''
  const file = event.target?.files?.[0] || null
  selectedFile.value = file
}

async function submitCertificate() {
  if (!selectedFile.value) {
    errorMessage.value = '마라톤 기록증 이미지를 선택해 주세요.'
    return
  }

  const seq = ++requestSeq
  const targetMarathonId = props.marathonId
  const targetFile = selectedFile.value

  uploading.value = true
  errorMessage.value = ''
  successMessage.value = ''
  try {
    const data = await uploadMarathonCertificate(targetMarathonId, targetFile)
    if (seq !== requestSeq) return
    verified.value = true
    verification.value = data.verification || null
    selectedFile.value = null
    if (fileInput.value) fileInput.value.value = ''
    successMessage.value = data.message || '마라톤 참여 인증이 완료되었습니다.'
    emit('verified', verification.value)
  } catch (error) {
    if (seq !== requestSeq) return
    errorMessage.value = error.message || '기록증 인증에 실패했습니다.'
  } finally {
    if (seq === requestSeq) {
      uploading.value = false
    }
  }
}

watch(() => [props.marathonId, authState.member?.id], loadStatus, { immediate: true })

onBeforeUnmount(() => {
  requestSeq += 1
})
</script>

<template>
  <section class="note verification-box" aria-label="마라톤 참여 인증">
    <div class="row verification-header">
      <div>
        <b>마라톤 참여 인증</b>
        <VerifiedBadge v-if="verified" />
      </div>
      <RouterLink
        v-if="verified && authState.member"
        class="verification-link"
        to="/passport"
      >
        내 완주 도장 보기 ↗
      </RouterLink>
    </div>

    <p v-if="loading" class="verification-text">인증 상태를 확인하고 있습니다.</p>

    <template v-else-if="!isLoggedIn">
      <p class="verification-text">
        로그인 후 마라톤 기록증을 업로드하면 이 대회 리뷰에 <strong>참여 인증</strong> 배지가 표시됩니다.
      </p>
      <div class="verification-actions">
        <RouterLink class="btn" :to="loginRedirect">로그인하고 인증하기</RouterLink>
      </div>
    </template>

    <template v-else-if="verified">
      <p class="verification-text">
        참여 인증이 완료된 대회입니다.
        <template v-if="verification?.verifiedAt">
          ({{ formatDate(verification.verifiedAt) }} 인증)
        </template>
        이 대회 리뷰를 작성하면 자동으로 <strong>참여 인증</strong>이 표시됩니다.
      </p>
      <p v-if="successMessage" class="form-success" role="status">{{ successMessage }}</p>
    </template>

    <template v-else>
      <p class="verification-text">
        <template v-if="marathonName">{{ marathonName }} </template>마라톤 기록증 이미지를 올리면 AI가 대회 참가를 확인해 드립니다.
        <br />
        <small>개인정보 보호를 위해 업로드한 기록증 이미지는 검증 직후 서버에서 즉시 파기됩니다.</small>
      </p>

      <div class="verification-upload-row">
        <input
          ref="fileInput"
          type="file"
          accept="image/jpeg,image/png,image/webp,image/gif"
          :disabled="uploading"
          @change="handleFileChange"
        />
        <button
          type="button"
          class="btn primary"
          :disabled="uploading || !selectedFile"
          @click="submitCertificate"
        >
          {{ uploading ? '기록증 검사 중...' : '기록증 인증하기' }}
        </button>
      </div>

      <p v-if="errorMessage" class="form-error" role="alert">{{ errorMessage }}</p>
    </template>
  </section>
</template>

<style scoped>
.verification-box {
  margin: 16px 0;
  padding: 14px 16px;
}

.verification-header {
  align-items: center;
  margin-bottom: 6px;
}

.verification-link {
  color: var(--red);
  font-size: 13px;
  font-weight: 700;
  white-space: nowrap;
}

.verification-text {
  font-size: 13px;
  line-height: 1.55;
  margin: 0 0 10px;
}

.verification-upload-row {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  align-items: center;
}

.verification-upload-row input[type='file'] {
  flex: 1 1 220px;
  min-width: 0;
  font-size: 13px;
}

.verification-actions {
  margin-top: 8px;
}
</style>
