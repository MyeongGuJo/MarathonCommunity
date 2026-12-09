<script setup>
import { computed, onMounted, ref } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import { communityRequest, marathonOptionsRequest } from '../services/api'

const route = useRoute()
const router = useRouter()
const isEdit = computed(() => !!route.params.postId)
const regions = ['서울', '부산', '대구', '인천', '광주', '대전', '울산', '세종', '경기', '강원', '충북', '충남', '전북', '전남', '경북', '경남', '제주']
const initialMarathonId = !isEdit.value && /^\d+$/.test(String(route.query.marathonId || ''))
  ? Number(route.query.marathonId)
  : null
const form = ref({ region: '서울', marathonId: initialMarathonId, title: '', content: '' })
const marathonOptions = ref([])
const marathonLoading = ref(true)
const marathonError = ref('')
const loading = ref(false)
const saving = ref(false)
const errorMessage = ref('')
const contentLength = computed(() => form.value.content.length)
const selectedMarathon = computed(() =>
  marathonOptions.value.find((item) => Number(item.marathonId) === Number(form.value.marathonId)) || null,
)

function formatDate(value) {
  if (!value) return '일정 미정'
  return new Date(`${value}T00:00:00`).toLocaleDateString('ko-KR')
}

async function loadMarathons() {
  marathonLoading.value = true
  marathonError.value = ''
  try {
    const data = await marathonOptionsRequest()
    marathonOptions.value = Array.isArray(data) ? data : []
  } catch (error) {
    marathonError.value = `마라톤 목록을 불러오지 못했습니다: ${error.message}`
  } finally {
    marathonLoading.value = false
  }
}

async function loadPost() {
  const post = await communityRequest(`/${route.params.postId}?increaseView=false`)
  form.value = {
    region: post.region,
    marathonId: post.marathonId ?? null,
    title: post.title,
    content: post.content,
  }
}

onMounted(async () => {
  const tasks = [loadMarathons()]
  if (isEdit.value) {
    loading.value = true
    tasks.push(
      loadPost().catch((error) => {
        errorMessage.value = error.message
      }).finally(() => {
        loading.value = false
      }),
    )
  }
  await Promise.all(tasks)
})

async function submit() {
  errorMessage.value = ''
  saving.value = true
  try {
    const payload = {
      ...form.value,
      marathonId: form.value.marathonId == null || form.value.marathonId === ''
        ? null
        : Number(form.value.marathonId),
    }
    if (isEdit.value) {
      await communityRequest(`/${route.params.postId}`, { method: 'PUT', body: payload })
      await router.replace(`/community/posts/${route.params.postId}`)
    } else {
      const result = await communityRequest('', { method: 'POST', body: payload })
      await router.replace(`/community/posts/${result.postId}`)
    }
  } catch (error) {
    errorMessage.value = error.message
  } finally {
    saving.value = false
  }
}
</script>

<template>
  <section class="content-width form-page">
    <div class="form-page-heading">
      <RouterLink class="back-link" to="/community">← 커뮤니티 목록</RouterLink>
      <p class="eyebrow">SHARE YOUR RUNNING STORY</p>
      <h1>{{ isEdit ? '게시글 수정' : '새로운 이야기 작성' }}</h1>
      <p>나의 경험과 정보를 다른 러너들과 나눠보세요.</p>
    </div>
    <div v-if="loading" class="state-panel">게시글 정보를 불러오고 있습니다.</div>
    <form v-else class="post-form-card" @submit.prevent="submit">
      <label for="postRegion">지역</label>
      <select id="postRegion" v-model="form.region" required>
        <option v-for="region in regions" :key="region" :value="region">{{ region }}</option>
      </select>

      <label for="postMarathon">관련 마라톤 대회 <span class="optional-label">선택 사항</span></label>
      <select
        id="postMarathon"
        v-model="form.marathonId"
        :disabled="marathonLoading || marathonOptions.length === 0"
      >
        <option :value="null">대회와 연결하지 않음</option>
        <option
          v-for="marathon in marathonOptions"
          :key="marathon.marathonId"
          :value="marathon.marathonId"
        >
          {{ marathon.name }} · {{ formatDate(marathon.eventDate) }} · {{ marathon.location || '장소 미정' }}
        </option>
      </select>
      <p v-if="marathonLoading" class="form-help">마라톤 대회 목록을 불러오고 있습니다.</p>
      <p v-else-if="marathonError" class="form-help form-help-error" role="alert">{{ marathonError }}</p>
      <p v-else-if="marathonOptions.length === 0" class="form-help">현재 선택할 수 있는 마라톤 대회가 없습니다. 대회 연결 없이 작성할 수 있습니다.</p>
      <p v-else class="form-help">대회를 선택하면 게시글 목록과 상세 화면에 대회명, 개최일, 장소가 함께 표시됩니다.</p>
      <div v-if="selectedMarathon" class="selected-marathon-preview">
        <strong>{{ selectedMarathon.name }}</strong>
        <span>{{ formatDate(selectedMarathon.eventDate) }}</span>
        <span v-if="selectedMarathon.location">{{ selectedMarathon.location }}</span>
        <RouterLink
          class="selected-marathon-link"
          :to="`/marathons/${selectedMarathon.marathonId}`"
          target="_blank"
          rel="noopener"
        >
          대회 상세 보기 ↗
        </RouterLink>
      </div>

      <label for="postTitle">제목</label>
      <input id="postTitle" v-model.trim="form.title" type="text" placeholder="제목을 입력해 주세요." maxlength="100" minlength="2" required />
      <div class="content-label-row"><label for="postContent">내용</label><span>{{ contentLength.toLocaleString('ko-KR') }} / 10,000</span></div>
      <textarea id="postContent" v-model="form.content" placeholder="러닝 경험, 대회 후기, 훈련 팁 등 자유롭게 작성해 주세요." maxlength="10000" minlength="5" rows="14" required></textarea>
      <p v-if="errorMessage" class="form-error" role="alert">{{ errorMessage }}</p>
      <div class="form-actions">
        <RouterLink class="button button-quiet" to="/community">취소</RouterLink>
        <button class="button button-accent button-large" type="submit" :disabled="saving">{{ saving ? '저장 중...' : isEdit ? '수정 완료' : '게시글 등록' }}</button>
      </div>
    </form>
  </section>
</template>
