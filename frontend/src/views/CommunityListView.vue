<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import { communityRequest } from '../services/api'

const route = useRoute()
const router = useRouter()
const regions = ['전국', '서울', '부산', '대구', '인천', '광주', '대전', '울산', '세종', '경기', '강원', '충북', '충남', '전북', '전남', '경북', '경남', '제주']
const selectedRegion = ref(typeof route.query.region === 'string' ? route.query.region : '전국')
const keywordInput = ref(typeof route.query.keyword === 'string' ? route.query.keyword : '')
const keyword = ref(keywordInput.value)
const page = ref(Math.max(1, Number(route.query.page) || 1))
const pageData = ref({ posts: [], page: 1, totalCount: 0, totalPages: 0 })
const loading = ref(true)
const errorMessage = ref('')

const pageNumbers = computed(() => {
  const total = pageData.value.totalPages || 0
  const current = pageData.value.page || 1
  const start = Math.max(1, current - 2)
  const end = Math.min(total, Math.max(5, current + 2))
  return total ? Array.from({ length: end - start + 1 }, (_, index) => start + index) : []
})

async function loadPosts() {
  loading.value = true
  errorMessage.value = ''
  try {
    const params = new URLSearchParams({ page: String(page.value) })
    if (selectedRegion.value !== '전국') params.set('region', selectedRegion.value)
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
    path: '/community',
    query: {
      ...(selectedRegion.value !== '전국' ? { region: selectedRegion.value } : {}),
      ...(keyword.value ? { keyword: keyword.value } : {}),
    },
  })
  await loadPosts()
}

async function movePage(nextPage) {
  if (nextPage < 1 || nextPage > pageData.value.totalPages || nextPage === page.value) return
  page.value = nextPage
  await router.replace({ query: { ...route.query, page: String(nextPage) } })
  await loadPosts()
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

watch(() => route.query.region, (value) => {
  if (typeof value === 'string' && regions.includes(value)) selectedRegion.value = value
  else if (!value) selectedRegion.value = '전국'
})

onMounted(loadPosts)
</script>

<template>
  <section class="community-hero">
    <div class="content-width community-hero-inner">
      <div>
        <p class="eyebrow eyebrow-light">MARATHONER COMMUNITY</p>
        <h1>러너들의 이야기가<br /><em>모이는 곳.</em></h1>
        <p>대회 후기부터 훈련 팁까지, 달리는 사람들의 경험을 나눠보세요.</p>
      </div>
      <div class="community-hero-stat"><strong>{{ pageData.totalCount.toLocaleString('ko-KR') }}</strong><span>COMMUNITY POSTS</span></div>
    </div>
  </section>

  <section class="community-page content-width">
    <div class="community-toolbar">
      <div>
        <p class="eyebrow">FIND YOUR RUNNERS</p>
        <h2>지역별 커뮤니티</h2>
      </div>
      <RouterLink class="button button-dark" to="/community/write">게시글 작성 <span>↗</span></RouterLink>
    </div>

    <div class="filter-panel">
      <div class="region-filter" aria-label="지역 선택">
        <button v-for="region in regions" :key="region" :class="{ active: selectedRegion === region }" @click="selectedRegion = region; applyFilters()">{{ region }}</button>
      </div>
      <form class="search-form" @submit.prevent="applyFilters">
        <label class="sr-only" for="communitySearch">게시글 검색</label>
        <input id="communitySearch" v-model="keywordInput" type="search" placeholder="제목 또는 내용으로 검색" maxlength="50" />
        <button type="submit" class="button button-dark">검색</button>
      </form>
    </div>

    <div class="list-meta">
      <p><strong>{{ selectedRegion }}</strong> 게시글 <span>{{ pageData.totalCount.toLocaleString('ko-KR') }}개</span></p>
      <span>최신순</span>
    </div>

    <div v-if="loading" class="state-panel">게시글을 불러오고 있습니다.</div>
    <div v-else-if="errorMessage" class="state-panel state-error">{{ errorMessage }}</div>
    <div v-else-if="pageData.posts.length === 0" class="state-panel empty-state">
      <span class="empty-icon">◎</span>
      <h3>아직 등록된 게시글이 없습니다.</h3>
      <p>이 지역의 첫 번째 이야기를 남겨보세요.</p>
      <RouterLink class="button button-accent" to="/community/write">첫 게시글 작성하기</RouterLink>
    </div>
    <div v-else class="post-list">
      <article v-for="post in pageData.posts" :key="post.postId" class="post-row">
        <div class="post-row-region">{{ post.region }}</div>
        <div class="post-row-main">
          <div class="post-row-title-line">
            <RouterLink class="post-title" :to="`/community/posts/${post.postId}`">{{ post.title }}</RouterLink>
            <span v-if="post.marathonSummary" class="linked-marathon-badge">대회 연결</span>
          </div>
          <p class="post-excerpt">{{ post.content }}</p>
          <div class="post-row-meta"><span>{{ post.authorName }}</span><span>{{ new Date(post.createdAt).toLocaleDateString('ko-KR') }}</span><span>조회 {{ post.viewCount }}</span></div>
          <RouterLink
            v-if="post.marathonSummary"
            class="post-marathon-inline post-marathon-link"
            :to="`/marathons/${post.marathonSummary.marathonId}`"
          >
            <span>연결 대회</span><strong>{{ post.marathonSummary.name }}</strong>
            <span v-if="post.marathonSummary.eventDate">{{ new Date(`${post.marathonSummary.eventDate}T00:00:00`).toLocaleDateString('ko-KR') }}</span>
            <span v-if="post.marathonSummary.location">{{ post.marathonSummary.location }}</span>
            <span class="post-marathon-cta">대회 상세 →</span>
          </RouterLink>
        </div>
        <RouterLink class="post-row-arrow" :to="`/community/posts/${post.postId}`" aria-label="게시글 상세 보기">↗</RouterLink>
      </article>
    </div>

    <nav v-if="pageData.totalPages > 1" class="pagination" aria-label="게시글 페이지">
      <button :disabled="page <= 1" @click="movePage(page - 1)">←</button>
      <button v-for="number in pageNumbers" :key="number" :class="{ active: page === number }" @click="movePage(number)">{{ number }}</button>
      <button :disabled="page >= pageData.totalPages" @click="movePage(page + 1)">→</button>
    </nav>
  </section>
</template>
