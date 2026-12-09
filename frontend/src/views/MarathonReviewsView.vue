<script setup>
import { computed, onBeforeUnmount, ref, watch } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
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

function summarizeContent(content, maxLength = 200) {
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
  <div class="rv-shell">
    <header class="rv-sheet rv-header">
      <nav class="rv-nav" aria-label="리뷰 화면 이동">
        <RouterLink class="rv-brand" to="/">런슐랭.</RouterLink>
        <div class="rv-nav-links">
          <RouterLink v-if="!notFound" :to="`/marathons/${route.params.id}`">← 대회 상세</RouterLink>
          <RouterLink to="/community">커뮤니티</RouterLink>
        </div>
      </nav>
      <div v-if="marathon" class="rv-heading">
        <p class="rv-marathon-name">{{ marathon.name }}</p>
        <h1>러너 리뷰</h1>
      </div>
    </header>

    <main class="rv-sheet rv-main">
      <div v-if="loading" class="rv-state" aria-live="polite">
        <h2>러너 리뷰를 불러오고 있습니다</h2>
        <p>이 대회에 연결된 커뮤니티 후기를 조회하는 중입니다.</p>
      </div>

      <div v-else-if="notFound" class="rv-state" aria-live="polite">
        <p class="rv-kicker">404 · NOT FOUND</p>
        <h2>찾으시는 마라톤 대회가 없습니다</h2>
        <p>대회 번호가 잘못되었거나 아직 등록되지 않은 대회입니다.</p>
        <div class="rv-actions">
          <RouterLink class="rv-btn rv-btn-primary" to="/community">커뮤니티로 돌아가기</RouterLink>
        </div>
      </div>

      <div v-else-if="errorMessage" class="rv-state" aria-live="polite">
        <p class="rv-kicker">LOAD FAILED</p>
        <h2>리뷰 목록을 불러오지 못했습니다</h2>
        <p>{{ errorMessage }}</p>
        <div class="rv-actions">
          <button type="button" class="rv-btn rv-btn-primary" @click="loadData">다시 시도</button>
          <RouterLink class="rv-btn" :to="`/marathons/${route.params.id}`">대회 상세로 돌아가기</RouterLink>
        </div>
      </div>

      <template v-else>
        <div class="rv-toolbar">
          <div>
            <h2>전체 리뷰</h2>
            <p class="rv-note">
              이 대회에 연결된 커뮤니티 게시글 <strong>{{ reviewPage.totalCount.toLocaleString('ko-KR') }}건</strong>입니다.
            </p>
          </div>
          <RouterLink
            class="rv-btn rv-btn-primary"
            :to="{ path: '/community/write', query: { marathonId: String(marathon.marathonId) } }"
          >
            이 대회 후기 쓰기 ↗
          </RouterLink>
        </div>

        <div v-if="reviewPage.posts.length === 0" class="rv-empty">
          <h3>아직 등록된 러너 리뷰가 없습니다</h3>
          <p>이 대회에 참가한 경험이나 준비 팁을 첫 번째 후기로 남겨 보세요.</p>
          <RouterLink
            class="rv-btn rv-btn-primary"
            :to="{ path: '/community/write', query: { marathonId: String(marathon.marathonId) } }"
          >
            첫 후기 작성하기
          </RouterLink>
        </div>

        <div v-else class="rv-list">
          <article v-for="post in reviewPage.posts" :key="post.postId" class="rv-item">
            <div class="rv-item-meta">
              <span class="rv-region">{{ post.region }}</span>
              <span>{{ post.authorName }}</span>
              <span>{{ formatDate(post.createdAt) }}</span>
              <span>조회 {{ post.viewCount }}</span>
            </div>
            <h3>
              <RouterLink :to="`/community/posts/${post.postId}`">{{ post.title }}</RouterLink>
            </h3>
            <p class="rv-excerpt">{{ summarizeContent(post.content) }}</p>
            <RouterLink class="rv-origin-link" :to="`/community/posts/${post.postId}`">
              원문 게시글 보기 →
            </RouterLink>
          </article>
        </div>

        <nav v-if="reviewPage.totalPages > 1" class="rv-pagination" aria-label="리뷰 페이지">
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
    </main>
  </div>
</template>

<style scoped>
.rv-shell {
  --rv-ink: #19191a;
  --rv-red: #d50818;
  --rv-red-deep: #b81120;
  --rv-paper: #faf9f7;
  --rv-muted: #545352;
  --rv-sans: 'Noto Sans KR', 'DM Sans', 'Segoe UI', 'Malgun Gothic', sans-serif;

  min-height: 100vh;
  padding: 24px 0 48px;
  color: var(--rv-ink);
  font: 15px/1.65 var(--rv-sans);
  background: radial-gradient(ellipse at 50% -10%, #363639, #242426 62%, #1d1d1f);
}

.rv-sheet {
  width: min(950px, calc(100% - 32px));
  margin: 0 auto;
  background: var(--rv-paper);
  padding: 20px 32px;
  box-shadow:
    7px 0 0 #151517,
    -7px 0 0 #151517,
    0 22px 44px rgba(8, 8, 9, 0.72);
}

.rv-header {
  border-radius: 3px 3px 0 0;
  box-shadow:
    7px 0 0 #151517,
    -7px 0 0 #151517,
    0 -7px 0 #151517;
}

.rv-main {
  border-top: 1px solid #d4d2cd;
  border-radius: 0 0 4px 4px;
  padding-top: 24px;
  padding-bottom: 42px;
}

.rv-nav {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  min-height: 58px;
  border-top: 2px solid var(--rv-red);
  border-bottom: 1px solid #d8d6d2;
}

.rv-brand {
  color: var(--rv-red-deep);
  font-size: 27px;
  font-weight: 900;
  letter-spacing: -0.08em;
}

.rv-nav-links {
  display: flex;
  align-items: center;
  gap: 18px;
  font-size: 13px;
  font-weight: 800;
}

.rv-nav-links a {
  color: var(--rv-red-deep);
}

.rv-nav-links a:hover {
  text-decoration: underline;
  text-underline-offset: 4px;
}

.rv-heading {
  padding: 22px 0 12px;
}

.rv-marathon-name {
  margin: 0;
  color: var(--rv-muted);
  font-size: 14px;
  font-weight: 700;
}

.rv-heading h1 {
  margin: 6px 0 0;
  font-size: clamp(28px, 4.5vw, 44px);
  font-weight: 900;
  letter-spacing: -0.07em;
  line-height: 1.18;
}

.rv-toolbar {
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: 16px;
  margin-bottom: 20px;
}

.rv-toolbar h2 {
  margin: 0;
  font-size: 22px;
  font-weight: 800;
  letter-spacing: -0.05em;
}

.rv-note {
  margin: 4px 0 0;
  color: var(--rv-muted);
  font-size: 14px;
}

.rv-list {
  display: grid;
}

.rv-item {
  border-top: 1px solid #d4d2cd;
  padding: 18px 0;
}

.rv-item:last-child {
  border-bottom: 1px solid #d4d2cd;
}

.rv-item-meta {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 8px 12px;
  color: var(--rv-muted);
  font-size: 12px;
}

.rv-region {
  color: var(--rv-red-deep);
  font-weight: 800;
}

.rv-item h3 {
  margin: 6px 0;
  font-size: 18px;
  font-weight: 800;
  letter-spacing: -0.04em;
  word-break: keep-all;
}

.rv-item h3 a:hover {
  color: var(--rv-red-deep);
  text-decoration: underline;
  text-underline-offset: 4px;
}

.rv-excerpt {
  margin: 0 0 10px;
  color: #3e3d3c;
  font-size: 14px;
  line-height: 1.7;
  word-break: keep-all;
}

.rv-origin-link {
  color: var(--rv-red-deep);
  font-size: 12px;
  font-weight: 800;
  border-bottom: 1px solid #dca4aa;
  padding-bottom: 2px;
}

.rv-empty,
.rv-state {
  padding: 36px 24px;
  background: #f2eeeb;
  border-left: 3px solid var(--rv-red);
}

.rv-kicker {
  margin: 0 0 6px;
  color: var(--rv-red-deep);
  font-size: 11px;
  font-weight: 800;
  letter-spacing: 0.1em;
}

.rv-empty h3,
.rv-state h2 {
  margin: 0 0 8px;
  font-size: 20px;
  font-weight: 800;
}

.rv-empty p,
.rv-state p:not(.rv-kicker) {
  margin: 0;
  color: var(--rv-muted);
  font-size: 14px;
}

.rv-empty .rv-btn,
.rv-actions {
  margin-top: 18px;
}

.rv-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
}

.rv-btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  min-height: 38px;
  padding: 0 15px;
  border: 1px solid #c9c6c1;
  border-radius: 2px;
  background: #fff;
  color: var(--rv-ink);
  font-size: 13px;
  font-weight: 800;
  white-space: nowrap;
}

.rv-btn-primary {
  border-color: #19191b;
  background: #19191b;
  color: #fff;
}

.rv-btn-primary:hover {
  background: #2f2f33;
}

.rv-pagination {
  display: flex;
  justify-content: center;
  gap: 6px;
  margin-top: 26px;
}

.rv-pagination button {
  min-width: 34px;
  height: 34px;
  border: 1px solid #cbc9c3;
  background: #fff;
  color: var(--rv-ink);
  font-size: 13px;
  font-weight: 700;
}

.rv-pagination button.active {
  border-color: #19191b;
  background: #19191b;
  color: #fff;
}

@media (max-width: 680px) {
  .rv-sheet {
    width: calc(100% - 20px);
    padding: 16px 18px;
  }

  .rv-toolbar {
    flex-direction: column;
    align-items: flex-start;
  }
}
</style>
