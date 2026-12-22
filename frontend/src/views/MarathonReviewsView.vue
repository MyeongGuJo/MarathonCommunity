<script setup>
import { computed, onBeforeUnmount, ref, watch } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import MarathonReviewSummary from '../components/MarathonReviewSummary.vue'
import VerifiedBadge from '../components/VerifiedBadge.vue'
import AuthorVerificationLink from '../components/AuthorVerificationLink.vue'
import { marathonDetailRequest, marathonReviewsRequest } from '../services/api'

const route = useRoute()
const router = useRouter()

const marathon = ref(null)
const reviewPage = ref({ posts: [], page: 1, pageSize: 10, totalCount: 0, totalPages: 0 })
const loading = ref(true)
const notFound = ref(false)
const errorMessage = ref('')
const previousTitle = document.title

const currentPage = computed(() => Math.max(1, Number(route.query.page) || 1))

const pageNumbers = computed(() => {
  const total = reviewPage.value.totalPages || 0
  const current = reviewPage.value.page || 1
  const start = Math.max(1, current - 2)
  const end = Math.min(total, Math.max(5, current + 2))
  return total ? Array.from({ length: end - start + 1 }, (_, index) => start + index) : []
})

function formatDate(value) {
  if (!value) return ''
  const date = new Date(value)
  if (Number.isNaN(date.getTime())) return ''
  return date.toLocaleDateString('ko-KR')
}

function summarizeContent(content, maxLength = 160) {
  if (!content) return ''
  const normalized = content.replace(/\s+/g, ' ').trim()
  if (normalized.length <= maxLength) return normalized
  return `${normalized.slice(0, maxLength).trimEnd()}…`
}

async function loadData() {
  const rawId = String(route.params.id || '').trim()
  loading.value = true
  notFound.value = false
  errorMessage.value = ''

  if (!/^\d+$/.test(rawId) || Number(rawId) <= 0) {
    loading.value = false
    notFound.value = true
    document.title = '대회를 찾을 수 없습니다 · 런슐랭'
    return
  }

  try {
    const [detailData, reviewsData] = await Promise.all([
      marathonDetailRequest(rawId),
      marathonReviewsRequest(rawId, currentPage.value),
    ])
    marathon.value = detailData
    reviewPage.value = reviewsData
    document.title = `${detailData.name} 러너 리뷰 · 런슐랭`
  } catch (error) {
    if (error.status === 404) {
      notFound.value = true
      document.title = '대회를 찾을 수 없습니다 · 런슐랭'
    } else {
      errorMessage.value = error.message || '리뷰 목록을 불러오지 못했습니다.'
      document.title = '리뷰 조회 오류 · 런슐랭'
    }
  } finally {
    loading.value = false
  }
}

async function movePage(nextPage) {
  if (nextPage < 1 || nextPage > reviewPage.value.totalPages || nextPage === reviewPage.value.page) return
  await router.replace({
    path: `/marathons/${route.params.id}/reviews`,
    query: nextPage === 1 ? {} : { page: String(nextPage) },
  })
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

watch(() => [route.params.id, route.query.page], loadData, { immediate: true })

onBeforeUnmount(() => {
  document.title = previousTitle
})
</script>

<template>
  <div class="bar">
    <b>러너 리뷰</b>
    <RouterLink v-if="!notFound" :to="`/marathons/${route.params.id}`">대회 상세 ↗</RouterLink>
    <RouterLink v-else to="/community">여행기 목록 ↗</RouterLink>
  </div>

  <div v-if="loading" class="state-box" aria-live="polite">
    <h2>러너 리뷰를 불러오고 있습니다</h2>
    <p>이 대회에 연결된 커뮤니티 후기를 조회하는 중입니다.</p>
  </div>

  <div v-else-if="notFound" class="state-box" aria-live="polite">
    <span class="label">404 · NOT FOUND</span>
    <h2>찾으시는 마라톤 대회가 없습니다</h2>
    <p>대회 번호가 잘못되었거나 아직 등록되지 않은 대회입니다.</p>
    <div class="buttons" style="justify-content: center">
      <RouterLink class="btn primary" to="/community">여행기 목록으로</RouterLink>
    </div>
  </div>

  <div v-else-if="errorMessage" class="state-box" aria-live="polite">
    <span class="label">LOAD FAILED</span>
    <h2>리뷰 목록을 불러오지 못했습니다</h2>
    <p>{{ errorMessage }}</p>
    <div class="buttons" style="justify-content: center">
      <button type="button" class="btn primary" @click="loadData">다시 시도</button>
      <RouterLink class="btn" :to="`/marathons/${route.params.id}`">대회 상세로</RouterLink>
    </div>
  </div>

  <template v-else-if="marathon">
    <h1>{{ marathon.name }}</h1>

    <MarathonReviewSummary
      v-if="reviewPage.totalCount > 0"
      :key="marathon.marathonId"
      :marathon-id="marathon.marathonId"
    />

    <div class="row reviews-toolbar">
      <h2>전체 리뷰 ({{ reviewPage.totalCount.toLocaleString('ko-KR') }}건)</h2>
      <RouterLink
        class="btn primary"
        :to="{ path: '/community/write', query: { marathonId: String(marathon.marathonId), requireMarathon: 'true' } }"
      >
        리뷰 쓰기
      </RouterLink>
    </div>

    <div v-if="reviewPage.posts.length === 0" class="state-box">
      <p>아직 등록된 러너 리뷰가 없습니다.</p>
      <div class="buttons" style="justify-content: center">
        <RouterLink
          class="btn primary"
          :to="{ path: '/community/write', query: { marathonId: String(marathon.marathonId), requireMarathon: 'true' } }"
        >
          첫 후기 작성하기
        </RouterLink>
      </div>
    </div>

    <div v-else id="list" class="block">
      <RouterLink
        v-for="post in reviewPage.posts"
        :key="post.postId"
        class="line"
        :to="`/community/posts/${post.postId}`"
      >
        <div>
          <strong>
            {{ post.title }}
            <VerifiedBadge v-if="post.verifiedParticipation" />
          </strong>
          <small>
            {{ post.region }} · <AuthorVerificationLink :member-id="post.memberId" :author-name="post.authorName" /> · {{ formatDate(post.createdAt) }} · 조회 {{ post.viewCount }}
          </small>
          <p class="excerpt">{{ summarizeContent(post.content, 130) }}</p>
        </div>
        ↗
      </RouterLink>
    </div>

    <nav v-if="reviewPage.totalPages > 1" class="pagination" aria-label="리뷰 페이지">
      <button type="button" :disabled="reviewPage.page <= 1" @click="movePage(reviewPage.page - 1)">←</button>
      <button
        v-for="num in pageNumbers"
        :key="num"
        type="button"
        :class="{ active: reviewPage.page === num }"
        @click="movePage(num)"
      >
        {{ num }}
      </button>
      <button
        type="button"
        :disabled="reviewPage.page >= reviewPage.totalPages"
        @click="movePage(reviewPage.page + 1)"
      >
        →
      </button>
    </nav>
  </template>
</template>

<style scoped>
.reviews-toolbar {
  margin: 24px 0 14px;
}

.excerpt {
  margin-top: 6px;
  font-size: 13px;
  line-height: 1.55;
}
</style>
