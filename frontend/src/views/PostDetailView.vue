<script setup>
import { courseNames, ratingFields } from '../services/reviewRating'
import CommentSection from '../components/CommentSection.vue'
import VerifiedBadge from '../components/VerifiedBadge.vue'
import AuthorVerificationLink from '../components/AuthorVerificationLink.vue'
import { computed, inject, onMounted, ref } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import { authState, communityRequest } from '../services/api'

const route = useRoute()
const router = useRouter()
const setDetailNav = inject('setDetailNav')
const post = ref(null)
const loading = ref(true)
const errorMessage = ref('')
const deleting = ref(false)

const listPath = computed(() => post.value?.marathonId == null ? '/community/free' : '/community')

const isOwner = computed(
  () => !!post.value && !!authState.member && Number(post.value.memberId) === Number(authState.member.id),
)

function isExternalHttpUrl(value) {
  if (!value) return false
  try {
    const url = new URL(value)
    return url.protocol === 'http:' || url.protocol === 'https:'
  } catch {
    return false
  }
}

function formatDateTime(value) {
  if (!value) return ''
  const date = new Date(value)
  if (Number.isNaN(date.getTime())) return ''
  return date.toLocaleString('ko-KR')
}

function formatEventDate(value) {
  if (!value) return ''
  const date = new Date(`${value}T00:00:00`)
  if (Number.isNaN(date.getTime())) return value
  return date.toLocaleDateString('ko-KR')
}

async function loadPost() {
  loading.value = true
  errorMessage.value = ''
  try {
    post.value = await communityRequest(`/${route.params.postId}`)

    setDetailNav?.(post.value.marathonId == null ? 'free' : 'community')
  } catch (error) {
    errorMessage.value = error.message
  } finally {
    loading.value = false
  }
}

async function deletePost() {
  if (!window.confirm('게시글을 삭제하시겠습니까?')) return
  deleting.value = true
  try {
    await communityRequest(`/${route.params.postId}`, { method: 'DELETE' })
    await router.replace(listPath.value)
  } catch (error) {
    window.alert(error.message)
  } finally {
    deleting.value = false
  }
}

onMounted(loadPost)
</script>

<template>
  <div class="bar">
    <b>러너의 기록</b>
    <RouterLink :to="listPath">목록으로 ↗</RouterLink>
  </div>

  <div v-if="loading" class="state-box">여행기를 불러오고 있습니다.</div>
  <div v-else-if="errorMessage" class="state-box">
    <p>{{ errorMessage }}</p>
    <div class="buttons" style="justify-content: center">
      <button type="button" class="btn" @click="loadPost">다시 시도</button>
      <RouterLink class="btn" :to="listPath">목록으로</RouterLink>
    </div>
  </div>
  <article v-else-if="post">
    <RouterLink
      v-if="post.marathonId != null && post.marathonSummary"
      :to="`/marathons/${post.marathonSummary.marathonId}`"
      class="label"
    >
      {{ post.marathonSummary.name }} ↗
    </RouterLink>
    <span v-else class="label">{{ post.marathonId == null ? '자유게시판' : `${post.region} · 러너 여행기` }}</span>

    <h1>
      {{ post.title }}
      <VerifiedBadge v-if="post.verifiedParticipation" />
    </h1>
    <small>
      <AuthorVerificationLink :member-id="post.memberId" :author-name="post.authorName" /> · <template v-if="post.region">{{ post.region }} · </template>{{ formatDateTime(post.createdAt) }} · 조회 {{ post.viewCount }}
    </small>

    <div v-if="post.marathonId != null && post.marathonSummary" class="note marathon-note">
      <div class="row">
        <div>
          <b>연결된 대회 · {{ post.marathonSummary.name }}</b>
          <p class="marathon-note-meta">
            <span v-if="post.marathonSummary.eventDate">{{ formatEventDate(post.marathonSummary.eventDate) }}</span>
            <span v-if="post.marathonSummary.location"> · {{ post.marathonSummary.location }}</span>
          </p>
        </div>
        <div class="marathon-note-links">
          <RouterLink :to="`/marathons/${post.marathonSummary.marathonId}`">대회 안내 ↗</RouterLink>
          <a
            v-if="isExternalHttpUrl(post.marathonSummary.detailUrl)"
            :href="post.marathonSummary.detailUrl"
            target="_blank"
            rel="noopener noreferrer"
          >
            공식 사이트 ↗
          </a>
        </div>
      </div>
    </div>
    <div v-else-if="post.marathonId" class="note">
      <b>연결된 대회 정보를 찾을 수 없습니다.</b>
      <p>대회 데이터 상태를 확인해 주세요.</p>
    </div>

    <aside v-if="post.rating" class="note">
      <strong>{{ courseNames[post.rating.courseType] || '대회' }} 참가자 평가 · 5점 만점</strong>
      <div v-for="field in ratingFields" :key="field.key">{{ field.label }} {{ post.rating[field.key] }}점</div>
      <p v-if="post.rating.tip">미리 알아두기 · {{ post.rating.tip }}</p>
    </aside>
    <p class="post-body">{{ post.content }}</p>

    <div class="buttons">
      <RouterLink
        v-if="post.marathonId != null && post.marathonSummary"
        class="btn"
        :to="`/marathons/${post.marathonSummary.marathonId}/reviews`"
      >
        대회 리뷰 보기
      </RouterLink>
      <RouterLink class="btn" :to="listPath">목록으로</RouterLink>
      <template v-if="isOwner">
        <RouterLink class="btn" :to="`/community/posts/${post.postId}/edit`">수정</RouterLink>
        <button type="button" class="btn btn-danger" :disabled="deleting" @click="deletePost">
          {{ deleting ? '삭제 중...' : '삭제' }}
        </button>
      </template>
    </div>
    <CommentSection :key="post.postId" :post-id="post.postId" />
  </article>
</template>

<style scoped>
.marathon-note {
  margin-top: 22px;
}

.marathon-note-meta {
  font-size: 13px !important;
  line-height: 1.5 !important;
  margin: 4px 0 0 !important;
  color: var(--muted) !important;
}

.marathon-note-links {
  display: flex;
  flex-direction: column;
  align-items: flex-end;
  gap: 4px;
  font-size: 13px;
  font-weight: 700;
  color: var(--red);
  white-space: nowrap;
}

.post-body {
  white-space: pre-wrap;
}
</style>
