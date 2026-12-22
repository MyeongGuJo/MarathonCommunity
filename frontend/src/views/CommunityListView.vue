<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import CoastIllustration from '../components/CoastIllustration.vue'
import VerifiedBadge from '../components/VerifiedBadge.vue'
import AuthorVerificationLink from '../components/AuthorVerificationLink.vue'
import { communityRequest } from '../services/api'

const route = useRoute()
const isFreeBoard = computed(() => route.path.startsWith('/community/free'))
const router = useRouter()
const regions = [
  '전국', '서울', '부산', '대구', '인천', '광주', '대전', '울산', '세종',
  '경기', '강원', '충북', '충남', '전북', '전남', '경북', '경남', '제주',
]
const selectedRegion = ref(typeof route.query.region === 'string' ? route.query.region : '전국')
const keywordInput = ref(typeof route.query.keyword === 'string' ? route.query.keyword : '')
const keyword = ref(keywordInput.value)
const page = ref(Math.max(1, Number(route.query.page) || 1))
const pageData = ref({ posts: [], page: 1, totalCount: 0, totalPages: 0 })
const loading = ref(true)
const errorMessage = ref('')

const featuredPost = computed(() => {
  if (page.value !== 1 || keyword.value || selectedRegion.value !== '전국') return null
  return pageData.value.posts[0] || null
})

const pageNumbers = computed(() => {
  const total = pageData.value.totalPages || 0
  const current = pageData.value.page || 1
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

function summarize(text, maxLength = 90) {
  if (!text) return ''
  const normalized = text.replace(/\s+/g, ' ').trim()
  if (normalized.length <= maxLength) return normalized
  return `${normalized.slice(0, maxLength).trimEnd()}…`
}

async function loadPosts() {
  loading.value = true
  errorMessage.value = ''
  try {
    const params = new URLSearchParams({ page: String(page.value), board: isFreeBoard.value ? 'free' : 'travel' })
    if (!isFreeBoard.value && selectedRegion.value !== '전국') params.set('region', selectedRegion.value)
    if (keyword.value) params.set('keyword', keyword.value)
    pageData.value = await communityRequest(`?${params.toString()}`)
  } catch (error) {
    errorMessage.value = error.message
  } finally {
    loading.value = false
  }
}

async function applyFilters() {
  page.value = 1
  keyword.value = keywordInput.value.trim()
  await router.replace({
    path: isFreeBoard.value ? '/community/free' : '/community',
    query: {
      ...(!isFreeBoard.value && selectedRegion.value !== '전국' ? { region: selectedRegion.value } : {}),
      ...(keyword.value ? { keyword: keyword.value } : {}),
    },
  })
  await loadPosts()
}

function selectRegion(region) {
  selectedRegion.value = region
  applyFilters()
}

async function movePage(nextPage) {
  if (nextPage < 1 || nextPage > pageData.value.totalPages || nextPage === page.value) return
  page.value = nextPage
  await router.replace({ query: { ...route.query, page: String(nextPage) } })
  await loadPosts()
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

watch(
  () => [route.query.region, route.path],
  ([value]) => {
    if (typeof value === 'string' && regions.includes(value)) selectedRegion.value = value
    else selectedRegion.value = '전국'
    page.value = Math.max(1, Number(route.query.page) || 1)
    keywordInput.value = typeof route.query.keyword === 'string' ? route.query.keyword : ''
    keyword.value = keywordInput.value
    loadPosts()
  },
)

onMounted(loadPosts)
</script>

<template>
  <div class="bar">
    <b>{{ isFreeBoard ? '자유게시판' : '러너 여행기' }}</b>
    <span>Runner’s Journal</span>
  </div>

  <h1 class="papername">{{ isFreeBoard ? '러너들의 자유게시판' : '러너들의 여행기' }}</h1>

  <RouterLink
    v-if="!loading && !errorMessage && featuredPost"
    class="lead"
    :to="`/community/posts/${featuredPost.postId}`"
  >
    <div class="illustration">
      <CoastIllustration />
    </div>
    <div>
      <span class="label">
        {{ isFreeBoard ? '자유게시판 · ' : '이달의 기고 · ' }}<AuthorVerificationLink :member-id="featuredPost.memberId" :author-name="featuredPost.authorName" /> · 댓글 {{ (featuredPost.commentCount ?? 0).toLocaleString('ko-KR') }}
      </span>
      <h2>
        {{ featuredPost.title }}
        <VerifiedBadge v-if="featuredPost.verifiedParticipation" />
      </h2>
      <p>{{ summarize(featuredPost.content, 95) }}</p>
    </div>
  </RouterLink>

  <div class="row">
    <h2>{{ isFreeBoard ? '자유게시판 이야기' : '지역별 이야기' }}</h2>
    <RouterLink class="btn primary" :to="isFreeBoard ? '/community/free/write' : '/community/write'">글쓰기</RouterLink>
  </div>

  <div v-if="!isFreeBoard" class="chips" role="group" aria-label="지역 선택">
    <button
      v-for="region in regions"
      :key="region"
      type="button"
      :class="{ selected: selectedRegion === region }"
      @click="selectRegion(region)"
    >
      {{ region === '전국' ? '전체' : region }}
    </button>
  </div>

  <form class="row search-row" @submit.prevent="applyFilters">
    <label class="sr-only" for="communitySearch">게시글 검색</label>
    <input
      id="communitySearch"
      v-model="keywordInput"
      type="search"
      placeholder="제목 또는 내용으로 검색"
      maxlength="50"
    />
    <button type="submit" class="btn">검색</button>
  </form>

  <div class="list-summary">
    <small>
      <strong>{{ isFreeBoard ? '자유게시판' : selectedRegion === '전국' ? '전체' : selectedRegion }}</strong>
      이야기 {{ pageData.totalCount.toLocaleString('ko-KR') }}편
    </small>
  </div>

  <div v-if="loading" class="state-box">여행기를 불러오고 있습니다.</div>
  <div v-else-if="errorMessage" class="state-box">
    <p>{{ errorMessage }}</p>
    <button type="button" class="btn" @click="loadPosts">다시 시도</button>
  </div>
  <div v-else-if="pageData.posts.length === 0" class="state-box">
    <p>아직 등록된 여행기가 없습니다. 첫 이야기를 남겨보세요.</p>
    <div class="buttons" style="justify-content: center">
      <RouterLink class="btn primary" :to="isFreeBoard ? '/community/free/write' : '/community/write'">첫 글 쓰기</RouterLink>
    </div>
  </div>
  <div v-else id="list" class="block">
    <RouterLink
      v-for="post in pageData.posts"
      :key="post.postId"
      class="line"
      :to="`/community/posts/${post.postId}`"
    >
      <div>
        <strong>
          {{ post.title }}
          <VerifiedBadge v-if="post.verifiedParticipation" />
          <span
            class="comment-count"
            :class="{ empty: !(post.commentCount > 0) }"
            :aria-label="`댓글 ${post.commentCount ?? 0}개`"
          >[{{ (post.commentCount ?? 0).toLocaleString('ko-KR') }}]</span>
        </strong>
        <small>
          {{ !isFreeBoard && post.region ? post.region + ' · ' : '' }}<AuthorVerificationLink :member-id="post.memberId" :author-name="post.authorName" /> · {{ formatDate(post.createdAt) }}
          <template v-if="!isFreeBoard && post.marathonSummary"> · {{ post.marathonSummary.name }}</template>
        </small>
      </div>
      ↗
    </RouterLink>
  </div>

  <nav v-if="pageData.totalPages > 1" class="pagination" aria-label="게시글 페이지">
    <button type="button" :disabled="page <= 1" @click="movePage(page - 1)">←</button>
    <button
      v-for="number in pageNumbers"
      :key="number"
      type="button"
      :class="{ active: page === number }"
      @click="movePage(number)"
    >
      {{ number }}
    </button>
    <button type="button" :disabled="page >= pageData.totalPages" @click="movePage(page + 1)">→</button>
  </nav>
</template>

<style scoped>
.search-row {
  max-width: 420px;
  margin: 12px 0 18px;
}

.list-summary {
  margin-bottom: 10px;
}

.comment-count {
  margin-left: 6px;
  font-family: var(--sans);
  font-size: 13px;
  font-weight: 700;
  font-variant-numeric: tabular-nums;
  color: var(--red);
}

.comment-count.empty {
  color: var(--muted);
  font-weight: 600;
}
</style>
