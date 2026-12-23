<script setup>
import { computed, onMounted, ref } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import MarathonVerificationBox from '../components/MarathonVerificationBox.vue'
import { communityRequest, marathonOptionsRequest } from '../services/api'
import { courseNames, ratingFields } from '../services/reviewRating'

const route = useRoute()
const router = useRouter()
const isEdit = computed(() => !!route.params.postId)
const isDedicatedFreeBoard = computed(() => route.path.startsWith('/community/free'))
const requiresMarathon = computed(() => route.query.requireMarathon === 'true')
const isFreeBoard = computed(
  () => isDedicatedFreeBoard.value || (!requiresMarathon.value && form.value.marathonId == null),
)
const regions = [
  '서울', '부산', '대구', '인천', '광주', '대전', '울산', '세종',
  '경기', '강원', '충북', '충남', '전북', '전남', '경북', '경남', '제주',
]
const initialMarathonId =
  !isEdit.value && /^\d+$/.test(String(route.query.marathonId || ''))
    ? Number(route.query.marathonId)
    : null

const form = ref({ region: '서울', marathonId: initialMarathonId, title: '', content: '' })
const rating = ref(null)
function toggleRating(enabled) {
  rating.value = enabled ? { courseType: null, beginner: null, personalBest: null, scenery: null, tip: '' } : null
}

const marathonOptions = ref([])
const marathonLoading = ref(true)
const marathonError = ref('')
const loading = ref(false)
const saving = ref(false)
const errorMessage = ref('')

const contentLength = computed(() => form.value.content.length)
const selectedMarathon = computed(
  () => marathonOptions.value.find((item) => Number(item.marathonId) === Number(form.value.marathonId)) || null,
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
    marathonOptions.value = Array.isArray(data) ? data.filter(race => race.status === 'FINISHED') : []
  } catch (error) {
    marathonError.value = `마라톤 목록을 불러오지 못했습니다: ${error.message}`
  } finally {
    marathonLoading.value = false
  }
}

async function loadPost() {
  const post = await communityRequest(`/${route.params.postId}?increaseView=false`)
  rating.value = post.rating ?? null
  form.value = {
    region: post.region || '',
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
      loadPost()
        .catch((error) => {
          errorMessage.value = error.message
        })
        .finally(() => {
          loading.value = false
        }),
    )
  }
  await Promise.all(tasks)
})

const blockedReview = computed(() => !isFreeBoard.value && !selectedMarathon.value)

async function submit() {
  if (blockedReview.value) {
    errorMessage.value = '리뷰를 작성할 종료된 대회를 선택해 주세요.'
    return
  }
  errorMessage.value = ''
  saving.value = true
  try {
    const payload = {
      ...form.value,
      rating: !isFreeBoard.value && rating.value
        ? { ...rating.value, tip: rating.value.tip?.trim() || null }
        : null,
      region: isFreeBoard.value ? null : form.value.region,
      marathonId: isFreeBoard.value || form.value.marathonId == null || form.value.marathonId === '' ? null : Number(form.value.marathonId),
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
  <div class="bar">
    <b>{{ isFreeBoard ? '자유게시판' : '러너 여행기' }}</b>
    <RouterLink :to="isFreeBoard ? '/community/free' : '/community'">목록으로 ↗</RouterLink>
  </div>

  <article>
    <h1>{{ isEdit ? '게시글 수정' : '새 글 쓰기' }}</h1>

    <div v-if="loading" class="state-box">게시글 정보를 불러오고 있습니다.</div>

    <form v-else @submit.prevent="submit">
      <label v-if="!isFreeBoard" for="postRegion">
        지역
        <select id="postRegion" v-model="form.region" required>
          <option v-for="region in regions" :key="region" :value="region">{{ region }}</option>
        </select>
      </label>

      <label v-if="!isDedicatedFreeBoard" for="postMarathon">
        대회 선택 <small class="optional-note">{{ requiresMarathon ? '(필수)' : '(선택 사항)' }}</small>
        <select
          id="postMarathon"
          v-model="form.marathonId"
          @change="rating = null"
          :disabled="marathonLoading || marathonOptions.length === 0"
          :required="requiresMarathon"
        >
          <option :value="null" :disabled="requiresMarathon">
            {{ requiresMarathon ? '마라톤을 선택해 주세요' : '대회 연결 없이 자유게시판에 작성' }}
          </option>
          <option
            v-for="marathon in marathonOptions"
            :key="marathon.marathonId"
            :value="marathon.marathonId"
          >
            {{ marathon.name }} · {{ formatDate(marathon.eventDate) }} · {{ marathon.location || '장소 미정' }}
          </option>
        </select>
      </label>

      <small v-if="!isDedicatedFreeBoard && marathonLoading" class="field-help">마라톤 대회 목록을 불러오고 있습니다.</small>
      <small v-else-if="!isDedicatedFreeBoard && marathonError" class="form-error" role="alert">{{ marathonError }}</small>
      <small v-else-if="!isDedicatedFreeBoard && marathonOptions.length === 0" class="field-help">
        현재 리뷰를 작성할 수 있는 종료된 대회가 없습니다.
      </small>

      <small v-else-if="!isDedicatedFreeBoard && form.marathonId && !selectedMarathon" class="form-error" role="alert">
        이 대회에는 리뷰를 작성할 수 없어요. 종료된 대회를 선택해 주세요.
      </small>
      <small v-else-if="!isDedicatedFreeBoard" class="field-help">종료된 대회만 리뷰를 작성할 수 있어요.</small>

      <div v-if="!isDedicatedFreeBoard && selectedMarathon" class="note preview-note">
        <div class="row">
          <div>
            <b>{{ selectedMarathon.name }}</b>
            <small class="preview-meta">
              {{ formatDate(selectedMarathon.eventDate) }}
              <template v-if="selectedMarathon.location"> · {{ selectedMarathon.location }}</template>
            </small>
          </div>
          <RouterLink
            class="preview-link"
            :to="`/marathons/${selectedMarathon.marathonId}`"
            target="_blank"
            rel="noopener"
          >
            대회 안내 ↗
          </RouterLink>
        </div>
      </div>

      <fieldset v-if="!isFreeBoard && selectedMarathon" class="rating-box">
        <legend>참가자 평가</legend>
        <label class="rating-toggle">
          <input type="checkbox" :checked="!!rating" @change="toggleRating($event.target.checked)" />
          코스와 만족도 남기기 (선택)
        </label>
        <template v-if="rating">
          <label>참가 코스
            <select v-model="rating.courseType">
              <option :value="null">코스 미선택</option>
              <option v-for="(name, type) in courseNames" :key="type" :value="type">{{ name }}</option>
            </select>
          </label>
          <small>1점은 매우 아쉬움, 5점은 매우 만족이에요.</small>
          <div v-for="field in ratingFields" :key="field.key" class="rating-row" role="group" :aria-label="field.label">
            <span>{{ field.label }}</span>
            <label v-for="score in 5" :key="score">
              <input v-model="rating[field.key]" type="radio" :name="field.key" :value="score"
                :aria-label="field.label + ' ' + score + '점'" required />
              <span>{{ score }}</span>
            </label>
          </div>
          <label>다음 러너에게 한마디 (선택)
            <input v-model="rating.tip" maxlength="150" placeholder="급수대, 언덕 등 미리 알면 좋은 팁을 남겨주세요" />
          </label>
        </template>
      </fieldset>

      <MarathonVerificationBox
        v-if="!isDedicatedFreeBoard && selectedMarathon"
        :marathon-id="selectedMarathon.marathonId"
        :marathon-name="selectedMarathon.name"
      />

      <label for="postTitle">
        제목
        <input
          id="postTitle"
          v-model.trim="form.title"
          type="text"
          placeholder="제목을 입력해 주세요."
          minlength="2"
          maxlength="100"
          required
        />
      </label>

      <label for="postContent">
        <span class="row label-row">
          <span>내용</span>
          <small>{{ contentLength.toLocaleString('ko-KR') }} / 10,000</small>
        </span>
        <textarea
          id="postContent"
          v-model="form.content"
          placeholder="러닝 경험, 대회 후기, 훈련 팁 등 자유롭게 작성해 주세요."
          minlength="5"
          maxlength="10000"
          required
        />
      </label>

      <p v-if="errorMessage" class="form-error" role="alert">{{ errorMessage }}</p>

      <div class="buttons">
        <button class="btn primary" type="submit" :disabled="saving || blockedReview">
          {{ saving ? '저장 중...' : isEdit ? '수정 완료' : '등록' }}
        </button>
        <RouterLink class="btn" :to="isEdit ? `/community/posts/${route.params.postId}` : isFreeBoard ? '/community/free' : '/community'">
          취소
        </RouterLink>
      </div>
    </form>
  </article>
</template>

<style scoped>
.optional-note {
  font-weight: 400;
  margin-left: 6px;
}

.field-help {
  display: block;
  margin-top: -8px;
  margin-bottom: 12px;
}

.label-row {
  margin-bottom: 6px;
}

.preview-note {
  padding: 12px 16px;
}

.preview-meta {
  display: block;
  margin-top: 2px;
}

.preview-link {
  color: var(--red);
  font-size: 13px;
  font-weight: 700;
  white-space: nowrap;
}

label > input,
label > select,
label > textarea {
  margin-top: 6px;
}
.rating-box { min-width: 0; margin: 16px 0; padding: 14px; border: 1px solid #bda987; }
.rating-box legend { color: var(--red); font-weight: 700; }
.rating-box .rating-toggle { display: flex; align-items: center; gap: 8px; margin: 0; }
.rating-toggle input { width: auto; }
.rating-row { display: flex; align-items: center; flex-wrap: wrap; gap: 5px; margin: 10px 0; font-size: 14px; }
.rating-row > span { flex: 1; min-width: 110px; }
.rating-row label { position: relative; margin: 0; cursor: pointer; }
.rating-row input { margin: 0; width: 100%; height: 100%; position: absolute; opacity: 0; inset: 0; cursor: pointer; }
.rating-row label span { display: grid; place-items: center; width: 32px; height: 32px; border: 1px solid #ad997b; border-radius: 50%; }
.rating-row input:checked + span { background: #244d42; color: #fff6df; }
.rating-row input:focus-visible + span { outline: 2px solid var(--red); outline-offset: 2px; }
@media (max-width: 450px) { .rating-row > span { flex-basis: 100%; } }
</style>
