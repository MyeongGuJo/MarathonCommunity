<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { RouterLink } from 'vue-router'
import { marathonChatRequest } from '../services/api'

const MAX_LENGTH = 500
const MAX_BOOKMARKS = 8
const PAGE_TITLE = '런슐랭 AI 가이드'
const STORAGE_KEY = 'runchelin:ai-chat:v2'
const LEGACY_STORAGE_KEY = 'runchelin:ai-chat:v1'

const exampleQuestions = [
  '부산에서 하는 마라톤',
  '참가비 무료 대회',
  '5만 원 이하 하프',
  '경주 벚꽃 마라톤 후기 어때?',
  '풍경이 예쁜 경주 10km 대회 추천해줘',
  '경주 벚꽃 마라톤과 대한경제 마라톤 비교해줘',
]

const guideCriteria = [
  { label: '추천', text: '부산에서 열리는 5만 원 이하 하프 대회 찾아줘' },
  { label: '후기', text: '경주 벚꽃 마라톤 주차는 어때?' },
  { label: '비교', text: '경주 벚꽃 마라톤과 대한경제 마라톤 비교해줘' },
]

const previousTitle = document.title
const bookmarks = ref([])
const activeBookmarkId = ref(null)
const question = ref('')
const messages = ref([])
const pending = ref(false)
const activeQuestion = ref('')
const errorMessage = ref('')
const lastFailedQuestion = ref('')
const lastExchange = ref(null)

const inputRef = ref(null)
const chatBodyRef = ref(null)

let nextMessageId = 1
let nextBookmarkSeq = 1

const COURSE_TYPE_LABELS = {
  FULL: '풀코스',
  HALF: '하프',
  '10K': '10km',
  '5K': '5km',
  ETC: '기타 종목',
}

function formatCourseType(courseType) {
  if (!courseType) return ''
  return COURSE_TYPE_LABELS[courseType] || courseType
}

function formatShortDate(value) {
  if (!value || typeof value !== 'string') return ''
  const match = value.match(/^(\d{4})-(\d{2})-(\d{2})/)
  if (!match) return value
  return `${match[1]}. ${match[2]}. ${match[3]}.`
}

function formatPrice(price) {
  if (price === null || price === undefined) return '참가비 미등록'
  if (price === 0) return '무료'
  return `${Number(price).toLocaleString('ko-KR')}원`
}

function formatAppliedCriteria(criteria) {
  if (!criteria) return ''
  const parts = []
  if (criteria.region) parts.push(criteria.region)
  if (criteria.startDateFrom && criteria.startDateTo) {
    parts.push(`${formatShortDate(criteria.startDateFrom)} ~ ${formatShortDate(criteria.startDateTo)}`)
  } else if (criteria.startDateFrom) {
    parts.push(`${formatShortDate(criteria.startDateFrom)} 이후`)
  } else if (criteria.startDateTo) {
    parts.push(`${formatShortDate(criteria.startDateTo)} 이전`)
  }
  if (criteria.courseType) {
    parts.push(formatCourseType(criteria.courseType))
  }
  if (criteria.priceTo === 0 && (criteria.priceFrom == null || criteria.priceFrom === 0)) {
    parts.push('참가비 무료')
  } else if (criteria.priceFrom != null && criteria.priceTo != null) {
    parts.push(`${Number(criteria.priceFrom).toLocaleString('ko-KR')}원 ~ ${Number(criteria.priceTo).toLocaleString('ko-KR')}원`)
  } else if (criteria.priceFrom != null) {
    parts.push(`${Number(criteria.priceFrom).toLocaleString('ko-KR')}원 이상`)
  } else if (criteria.priceTo != null) {
    parts.push(`최대 ${Number(criteria.priceTo).toLocaleString('ko-KR')}원`)
  }
  return parts.join(' · ')
}

const trimmedQuestion = computed(() => question.value.trim())
const charCount = computed(() => question.value.length)
const isOverLimit = computed(() => charCount.value > MAX_LENGTH)
const isSendDisabled = computed(
  () => pending.value || trimmedQuestion.value.length === 0 || isOverLimit.value
)
const hasConversation = computed(() => messages.value.length > 0)

const appliedCriteria = computed(() => lastExchange.value?.appliedCriteria || null)
const recommendations = computed(() => lastExchange.value?.recommendations || [])
const reviewCards = computed(() => lastExchange.value?.reviewCards || [])
const showingReviews = computed(() => !pending.value && reviewCards.value.length > 0)
const comparing = computed(() => showingReviews.value && reviewCards.value.length > 1)
const comparisonTopics = computed(() =>
  [...new Set(reviewCards.value.flatMap(card => Object.keys(card.topics || {})))]
)
const opinionLabels = { positivePoints: '좋았던 점', negativePoints: '아쉬웠던 점' }
const comparisonCourses = computed(() =>
  [...new Set(reviewCards.value.flatMap(card => (card.courses || []).map(courseLabel)))]
)
function courseLabel(course) {
  return course.courseType && course.courseType !== 'ETC'
    ? formatCourseType(course.courseType) : course.rawName || '기타 종목'
}
function comparisonPrice(card, label) {
  const prices = (card.courses || []).filter(course => courseLabel(course) === label)
    .map(course => formatPrice(course.price))
  return [...new Set(prices)].join(' / ') || '정보 없음'
}
const reviewPicks = computed(() => lastExchange.value?.reviewRecommendations)
const showingPicks = computed(() => !pending.value && Array.isArray(reviewPicks.value))
const resultTitle = computed(() => {
  if (pending.value) return '답변 준비 중'
  if (errorMessage.value && !lastExchange.value) return '답변 오류'
  if (comparing.value) return '대회 비교'
  if (showingPicks.value) return '후기 기반 추천'
  if (showingReviews.value) return 'AI 리뷰 요약'
  if (recommendations.value.length || appliedCriteria.value) return '추천 대회'
  return lastExchange.value ? '대화 이어가기' : '가이드 이용법'
})
const isCourseMode = computed(() => Boolean(appliedCriteria.value?.courseType))
const hasPriceFilter = computed(
  () => appliedCriteria.value?.priceFrom != null || appliedCriteria.value?.priceTo != null
)

const resultBadgeText = computed(() => {
  if (pending.value) return '처리 중'
  if (errorMessage.value && !lastExchange.value) return '재시도 필요'
  if (showingPicks.value) return `${reviewPicks.value.length}개 대회`
  if (showingReviews.value) {
    if (reviewCards.value.length > 1) return `${reviewCards.value.length}개 대회`
    const count = reviewCards.value[0].reviews?.reviewCount
    return count == null ? '조회 실패' : `후기 ${count}건`
  }
  if (recommendations.value.length > 0) return `${recommendations.value.length}건`
  if (lastExchange.value && appliedCriteria.value) return '0건'
  return lastExchange.value ? '대화 중' : '새 대화'
})

const resultSubtitle = computed(() => {
  if (pending.value) return '잠시만 기다려 주세요.'
  if (errorMessage.value && !lastExchange.value) return '질문을 다시 보낼 수 있어요.'
  if (comparing.value) return '개최 정보 · 종목별 참가비 · 러너 후기'
  if (showingPicks.value) return formatAppliedCriteria(appliedCriteria.value) || '참가 후기가 분석된 대회 기준'
  if (showingReviews.value) return '러너들이 남긴 참가 후기'
  if (appliedCriteria.value) {
    return formatAppliedCriteria(appliedCriteria.value) || '요청하신 조건에 맞는 대회'
  }
  if (lastExchange.value) return '같은 책갈피에서 이어서 질문할 수 있어요.'
  return '대회 추천 · 후기 요약 · 대회 비교'
})

function cardTag(item, index) {
  const prefix = index === 0 ? '가이드 추천' : ''
  if (isCourseMode.value) {
    const label = item.courseName || formatCourseType(item.courseType) || '코스'
    return prefix ? `${prefix} · ${label}` : label
  }
  return prefix || '추천 대회'
}

function cardMeta(item) {
  const parts = []
  const dateText = formatShortDate(item.startDate)
  if (dateText) parts.push(dateText)
  if (item.region) parts.push(item.region)
  return parts.join(' · ')
}

function shouldShowCardPrice(item) {
  if (item.price === null || item.price === undefined) return false
  return isCourseMode.value || hasPriceFilter.value
}

function makeBookmarkTitle(exchange, fallbackQuestion) {
  const criteriaSummary = formatAppliedCriteria(exchange?.appliedCriteria)
  const raw = criteriaSummary || exchange?.question || fallbackQuestion || '대화 기록'
  const normalized = raw.replace(/\s+/g, ' ').trim()
  return normalized.length > 18 ? `${normalized.slice(0, 18)}…` : normalized
}

function sanitizeMessages(rawMessages) {
  if (!Array.isArray(rawMessages)) return []
  return rawMessages
    .filter(
      (msg) =>
        msg &&
        (msg.role === 'user' || msg.role === 'assistant') &&
        typeof msg.text === 'string'
    )
    .map((msg, index) => ({
      id: typeof msg.id === 'number' ? msg.id : index + 1,
      role: msg.role,
      text: msg.text,
    }))
}

function sanitizeExchange(rawExchange) {
  if (!rawExchange || typeof rawExchange !== 'object') return null
  return {
    question: typeof rawExchange.question === 'string' ? rawExchange.question : '',
    conversationId: typeof rawExchange.conversationId === 'string' ? rawExchange.conversationId : undefined,
    answer: typeof rawExchange.answer === 'string' ? rawExchange.answer : '',
    appliedCriteria: rawExchange.appliedCriteria || null,
    reviewRecommendations: Array.isArray(rawExchange.reviewRecommendations)
      ? rawExchange.reviewRecommendations.filter(pick => pick?.marathonId && Array.isArray(pick.reasons))
      : null,
    reviewCards: Array.isArray(rawExchange.reviewCards)
      ? rawExchange.reviewCards.filter(card => card?.marathon?.marathonId && card.marathon.name)
      : [],
    recommendations: Array.isArray(rawExchange.recommendations)
      ? rawExchange.recommendations
      : [],
  }
}

function syncActiveBookmarkSnapshot() {
  if (!activeBookmarkId.value) return
  const target = bookmarks.value.find((item) => item.id === activeBookmarkId.value)
  if (!target) return
  target.messages = messages.value.map((msg) => ({ ...msg }))
  target.lastExchange = lastExchange.value
    ? {
        ...lastExchange.value,
        recommendations: [...lastExchange.value.recommendations],
      }
    : null
  target.title = makeBookmarkTitle(target.lastExchange, target.messages[0]?.text)
}

function ensureActiveBookmark(firstQuestion) {
  if (activeBookmarkId.value) {
    syncActiveBookmarkSnapshot()
    return
  }
  const id = `bm-${Date.now()}-${nextBookmarkSeq++}`
  const created = {
    id,
    title: makeBookmarkTitle(lastExchange.value, firstQuestion),
    messages: messages.value.map((msg) => ({ ...msg })),
    lastExchange: lastExchange.value
      ? {
          ...lastExchange.value,
          recommendations: [...lastExchange.value.recommendations],
        }
      : null,
  }
  bookmarks.value = [created, ...bookmarks.value].slice(0, MAX_BOOKMARKS)
  activeBookmarkId.value = id
}

function loadBookmarkIntoView(bookmark) {
  messages.value = bookmark.messages.map((msg) => ({ ...msg }))
  lastExchange.value = bookmark.lastExchange
    ? {
        ...bookmark.lastExchange,
        recommendations: [...bookmark.lastExchange.recommendations],
      }
    : null
  const maxId = messages.value.reduce((max, msg) => Math.max(max, msg.id), 0)
  nextMessageId = Math.max(nextMessageId, maxId + 1)
}

function restoreConversation() {
  try {
    const rawV2 = window.sessionStorage.getItem(STORAGE_KEY)
    if (rawV2) {
      const saved = JSON.parse(rawV2)
      if (!saved || typeof saved !== 'object') return

      if (Array.isArray(saved.bookmarks)) {
        bookmarks.value = saved.bookmarks
          .filter((item) => item && typeof item.id === 'string')
          .slice(0, MAX_BOOKMARKS)
          .map((item) => {
            const restoredMessages = sanitizeMessages(item.messages)
            const restoredExchange = sanitizeExchange(item.lastExchange)
            return {
              id: item.id,
              title:
                typeof item.title === 'string' && item.title.trim()
                  ? item.title.trim()
                  : makeBookmarkTitle(restoredExchange, restoredMessages[0]?.text),
              messages: restoredMessages,
              lastExchange: restoredExchange,
            }
          })
      }

      if (typeof saved.activeBookmarkId === 'string') {
        const active = bookmarks.value.find((item) => item.id === saved.activeBookmarkId)
        if (active) {
          activeBookmarkId.value = active.id
          loadBookmarkIntoView(active)
        }
      }

      if (typeof saved.question === 'string') {
        question.value = saved.question.slice(0, MAX_LENGTH)
      }
      return
    }

    // Migrate legacy v1 session data if present
    const rawV1 = window.sessionStorage.getItem(LEGACY_STORAGE_KEY)
    if (!rawV1) return
    const legacy = JSON.parse(rawV1)
    if (!legacy || typeof legacy !== 'object') return

    const legacyMessages = sanitizeMessages(legacy.messages)
    const legacyExchange = sanitizeExchange(legacy.lastExchange)
    if (legacyMessages.length > 0 || legacyExchange) {
      const migrated = {
        id: `bm-${Date.now()}-${nextBookmarkSeq++}`,
        title: makeBookmarkTitle(legacyExchange, legacyMessages[0]?.text),
        messages: legacyMessages,
        lastExchange: legacyExchange,
      }
      bookmarks.value = [migrated]
      activeBookmarkId.value = migrated.id
      loadBookmarkIntoView(migrated)
    }
    if (typeof legacy.question === 'string') {
      question.value = legacy.question.slice(0, MAX_LENGTH)
    }
    window.sessionStorage.removeItem(LEGACY_STORAGE_KEY)
  } catch {
    // Ignore storage read errors
  }
}

function persistConversation() {
  try {
    if (bookmarks.value.length === 0 && !question.value) {
      window.sessionStorage.removeItem(STORAGE_KEY)
      return
    }
    window.sessionStorage.setItem(
      STORAGE_KEY,
      JSON.stringify({
        bookmarks: bookmarks.value,
        activeBookmarkId: activeBookmarkId.value,
        question: question.value,
      })
    )
  } catch {
    // Ignore storage write errors
  }
}

restoreConversation()

watch([bookmarks, activeBookmarkId, question], persistConversation, { deep: true })

onMounted(async () => {
  document.title = PAGE_TITLE
  if (messages.value.length > 0) {
    await scrollChatToBottom()
  }
})

onBeforeUnmount(() => {
  document.title = previousTitle
})

async function scrollChatToBottom() {
  await nextTick()
  if (chatBodyRef.value) {
    chatBodyRef.value.scrollTop = chatBodyRef.value.scrollHeight
  }
}

function selectExample(text) {
  if (pending.value) return
  question.value = text
  errorMessage.value = ''
  inputRef.value?.focus()
}

function handleKeydown(event) {
  if (
    event.key === 'Enter' &&
    !event.shiftKey &&
    !event.isComposing &&
    event.keyCode !== 229
  ) {
    event.preventDefault()
    if (!event.repeat) {
      submitQuestion()
    }
  }
}

async function sendQuestion(rawText) {
  const trimmed = rawText.trim()
  if (!trimmed || pending.value) return
  if (trimmed.length > MAX_LENGTH) {
    errorMessage.value = `질문은 ${MAX_LENGTH}자 이하로 입력해 주세요.`
    return
  }

  errorMessage.value = ''
  lastFailedQuestion.value = ''
  pending.value = true
  activeQuestion.value = trimmed

  const userMessageId = nextMessageId++
  messages.value.push({
    id: userMessageId,
    role: 'user',
    text: trimmed,
  })
  question.value = ''
  await scrollChatToBottom()

  try {
    const data = await marathonChatRequest(trimmed, lastExchange.value?.conversationId)
    messages.value.push({
      id: nextMessageId++,
      role: 'assistant',
      text: data.answer,
    })
    lastExchange.value = {
      conversationId: data.conversationId,
      question: trimmed,
      answer: data.answer,
      appliedCriteria: data.appliedCriteria,
      recommendations: data.recommendations,
      reviewCards: data.reviewCards || [],
      reviewRecommendations: data.reviewRecommendations ?? null,
    }
    ensureActiveBookmark(trimmed)
    await scrollChatToBottom()
  } catch (error) {
    messages.value = messages.value.filter((msg) => msg.id !== userMessageId)
    lastFailedQuestion.value = trimmed
    if (!question.value) {
      question.value = trimmed
    }
    errorMessage.value =
      error instanceof TypeError
        ? '서버에 연결할 수 없어요. 연결을 확인한 뒤 다시 시도해 주세요.'
        : error.message || '답변을 받지 못했어요. 잠시 후 다시 시도해 주세요.'
    inputRef.value?.focus()
  } finally {
    pending.value = false
    activeQuestion.value = ''
  }
}

function submitQuestion() {
  sendQuestion(question.value)
}

function retryLastQuestion() {
  const target = trimmedQuestion.value || lastFailedQuestion.value
  if (!target) return
  sendQuestion(target)
}

async function selectBookmark(id) {
  if (pending.value || activeBookmarkId.value === id) return
  const target = bookmarks.value.find((item) => item.id === id)
  if (!target) return
  activeBookmarkId.value = target.id
  errorMessage.value = ''
  lastFailedQuestion.value = ''
  question.value = ''
  loadBookmarkIntoView(target)
  await scrollChatToBottom()
}

function removeBookmark(id) {
  if (pending.value) return
  bookmarks.value = bookmarks.value.filter((item) => item.id !== id)
  if (activeBookmarkId.value === id) {
    activeBookmarkId.value = null
    messages.value = []
    lastExchange.value = null
    errorMessage.value = ''
    lastFailedQuestion.value = ''
  }
}

function resetConversation() {
  if (pending.value) return
  activeBookmarkId.value = null
  messages.value = []
  lastExchange.value = null
  errorMessage.value = ''
  lastFailedQuestion.value = ''
  question.value = ''
  inputRef.value?.focus()
}
</script>

<template>
  <div class="rg-shell">
    <header class="rg-header">
      <div class="rg-nav">
        <RouterLink class="rg-brand" to="/">
          런슐랭 <i>Race Guide</i>
        </RouterLink>
        <nav class="rg-links" aria-label="주요 메뉴">
          <RouterLink to="/">홈</RouterLink>
          <RouterLink to="/community">커뮤니티</RouterLink>
          <strong class="rg-current" aria-current="page">AI 가이드</strong>
        </nav>
      </div>
    </header>

    <main class="rg-book" :aria-label="PAGE_TITLE">
      <section class="rg-hero" aria-labelledby="hero-title">
        <div class="rg-hero-copy">
          <p class="rg-eyebrow">Race Guide</p>
          <h1 id="hero-title">{{ PAGE_TITLE }}</h1>
          <p class="rg-hero-desc">
            나에게 맞는 대회를 찾고, 러너들의 후기를 바탕으로 여러 대회를 비교해 보세요.
          </p>
        </div>
        <div class="rg-seal" aria-hidden="true">
          AI<br />Guide
        </div>
      </section>

      <nav
        v-if="bookmarks.length > 0"
        class="rg-bookmarks"
        aria-label="대화 책갈피"
      >
        <span class="rg-bookmarks-label">책갈피</span>
        <div class="rg-bookmark-list" role="tablist" aria-label="저장된 대화">
          <div
            v-for="bookmark in bookmarks"
            :key="bookmark.id"
            class="rg-bookmark-tab"
            :class="{ 'is-active': bookmark.id === activeBookmarkId }"
          >
            <button
              type="button"
              role="tab"
              class="rg-bookmark-btn"
              :aria-selected="bookmark.id === activeBookmarkId"
              :disabled="pending"
              @click="selectBookmark(bookmark.id)"
            >
              <span class="rg-ribbon" aria-hidden="true"></span>
              <span class="rg-bookmark-title">{{ bookmark.title }}</span>
              <span
                v-if="bookmark.lastExchange?.recommendations?.length"
                class="rg-bookmark-count"
              >
                {{ bookmark.lastExchange.recommendations.length }}
              </span>
            </button>
            <button
              type="button"
              class="rg-bookmark-close"
              :disabled="pending"
              :aria-label="`${bookmark.title} 책갈피 닫기`"
              @click="removeBookmark(bookmark.id)"
            >
              ×
            </button>
          </div>

          <button
            type="button"
            class="rg-bookmark-new"
            :class="{ 'is-active': activeBookmarkId === null }"
            :disabled="pending"
            @click="resetConversation"
          >
            + 새 대화
          </button>
        </div>
      </nav>

      <div class="rg-grid">
        <section class="rg-panel rg-chat" aria-labelledby="chat-title">
          <div class="rg-panel-head">
            <span class="rg-mark" aria-hidden="true">R</span>
            <div class="rg-panel-title">
              <h2 id="chat-title">가이드에게 물어보기</h2>
              <small>대회 추천 · 후기 요약 · 대회 비교</small>
            </div>
            <button
              v-if="hasConversation"
              type="button"
              class="rg-reset-btn"
              :disabled="pending"
              @click="resetConversation"
            >
              새 대화
            </button>
          </div>

          <div
            ref="chatBodyRef"
            class="rg-chat-body"
            role="log"
            aria-label="가이드 대화 내용"
            aria-live="polite"
          >
            <p class="rg-reply">
              어떤 대회가 궁금하세요? 원하는 조건을 알려주시거나 비교할 대회 이름을 적어 주세요.
            </p>

            <div class="rg-examples" aria-label="예시 질문">
              <button
                v-for="example in exampleQuestions"
                :key="example"
                type="button"
                :disabled="pending"
                @click="selectExample(example)"
              >
                {{ example }}
              </button>
            </div>

            <div
              v-for="msg in messages"
              :key="msg.id"
              :class="msg.role === 'user' ? 'rg-question' : 'rg-reply'"
            >
              <p>{{ msg.text }}</p>
            </div>

            <div v-if="pending" class="rg-reply rg-loading" aria-busy="true">
              <span class="rg-dots" aria-hidden="true">
                <i></i><i></i><i></i>
              </span>
              <span>답변을 준비하고 있어요…</span>
            </div>
          </div>

          <div v-if="errorMessage" class="rg-error" role="alert">
            <p>{{ errorMessage }}</p>
            <button
              type="button"
              class="rg-retry-btn"
              :disabled="pending"
              @click="retryLastQuestion"
            >
              다시 시도
            </button>
          </div>

          <form class="rg-composer" @submit.prevent="submitQuestion">
            <label class="sr-only" for="guide-question">AI 가이드에게 보낼 질문</label>
            <div class="rg-input-box" :class="{ 'is-disabled': pending }">
              <textarea
                id="guide-question"
                ref="inputRef"
                v-model="question"
                rows="2"
                :maxlength="MAX_LENGTH"
                :disabled="pending"
                :placeholder="lastExchange ? '이어서 궁금한 점을 물어보세요' : '예: 풍경이 좋은 경주 10km 대회 추천해줘'"
                @keydown="handleKeydown"
              ></textarea>
              <button type="submit" :disabled="isSendDisabled">
                {{ pending ? '확인 중…' : '보내기' }}
              </button>
            </div>
            <div class="rg-composer-meta">
              <small class="rg-hint">
                {{ lastExchange?.conversationId && (recommendations.length || reviewPicks?.length)
                  ? '추천 순서로 물어보세요. 예: 첫 번째 대회 후기 알려줘'
                  : '새 대화를 시작하면 이전 대화는 책갈피에 남아요.' }}
              </small>
              <small class="rg-counter" :class="{ 'is-limit': charCount >= MAX_LENGTH }">
                {{ charCount }} / {{ MAX_LENGTH }}
              </small>
            </div>
          </form>
        </section>

        <aside class="rg-panel rg-results" aria-labelledby="results-title">
          <header class="rg-results-head">
            <div>
              <h2 id="results-title">{{ resultTitle }}</h2>
              <small>{{ resultSubtitle }}</small>
            </div>
            <span class="rg-status-pill" :class="{ 'is-active': showingReviews || reviewPicks?.length || recommendations.length > 0 }">
              {{ resultBadgeText }}
            </span>
          </header>

          <div v-if="pending" class="rg-result-state">
            <article class="rg-guide-card rg-featured">
              <span class="rg-tag">보낸 질문</span>
              <h3>“{{ activeQuestion }}”</h3>
              <p class="rg-guide-text">
                후기 분석이나 대회 비교에는 시간이 조금 더 걸릴 수 있어요.
              </p>
            </article>
          </div>

          <div v-else-if="comparing" class="rg-result-state">
            <div class="rg-compare" role="region" aria-label="마라톤 대회 비교표" tabindex="0">
              <table>
                <thead>
                  <tr>
                    <th scope="col">대회</th>
                    <th v-for="{ marathon } in reviewCards" :key="marathon.marathonId" scope="col">
                      <RouterLink class="rg-card-title-link" :to="`/marathons/${marathon.marathonId}`">
                        {{ marathon.name }} ↗
                      </RouterLink>
                    </th>
                  </tr>
                </thead>
                <tbody>
                  <tr>
                    <th scope="row">개최일</th>
                    <td v-for="{ marathon } in reviewCards" :key="marathon.marathonId">{{ formatShortDate(marathon.eventDate) || '미정' }}</td>
                  </tr>
                  <tr>
                    <th scope="row">장소</th>
                    <td v-for="{ marathon } in reviewCards" :key="marathon.marathonId">{{ marathon.location || '정보 없음' }}</td>
                  </tr>
                  <tr v-for="course in comparisonCourses" :key="course">
                    <th scope="row">{{ course }}</th>
                    <td v-for="card in reviewCards" :key="card.marathon.marathonId">{{ comparisonPrice(card, course) }}</td>
                  </tr>
                  <tr class="rg-compare-count">
                    <th scope="row">러너 후기</th>
                    <td v-for="{ marathon, reviews, message } in reviewCards" :key="marathon.marathonId">
                      <template v-if="!reviews">{{ message || '조회 실패' }}</template>
                      <template v-else-if="!reviews.reviewCount">후기 없음</template>
                      <template v-else>{{ reviews.reviewCount }}건{{ reviews.reviewCount <= 2 ? ' · 소수 의견' : '' }}</template>
                    </td>
                  </tr>
                  <tr v-for="topic in comparisonTopics" :key="topic">
                    <th scope="row">{{ topic }}</th>
                    <td v-for="card in reviewCards" :key="card.marathon.marathonId">
                      <span :data-rating="card.topics?.[topic]">{{ card.topics?.[topic] || '정보 부족' }}</span>
                    </td>
                  </tr>
                  <tr v-for="(label, key) in opinionLabels" :key="key">
                    <th scope="row">{{ label }}</th>
                    <td v-for="{ marathon, reviews } in reviewCards" :key="marathon.marathonId">
                      <ul v-if="reviews?.[key]?.length">
                        <li v-for="point in reviews[key]" :key="point">{{ point }}</li>
                      </ul>
                      <template v-else>정보 부족</template>
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">자세히</th>
                    <td v-for="{ marathon } in reviewCards" :key="marathon.marathonId">
                      <RouterLink class="rg-detail-link" :to="`/marathons/${marathon.marathonId}/reviews`">전체 리뷰 →</RouterLink>
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
            <p class="rg-meta">주제별 평가는 대회 전체 후기 요약에서 관련 키워드를 찾아 분류했어요. 정보 부족은 평가 근거가 없다는 뜻이에요.</p>
          </div>

          <div v-else-if="showingPicks" class="rg-result-state">
            <div v-if="!reviewPicks.length" class="rg-empty">
              <strong>분석된 후기에서 조건에 맞는 근거를 찾지 못했어요.</strong>
              <p>지역이나 코스 범위를 넓히거나 다른 관심사를 물어보세요.</p>
            </div>
            <article v-for="(pick, index) in reviewPicks" :key="pick.marathonId" class="rg-guide-card rg-featured rg-review">
              <div class="rg-card-top">
                <span class="rg-tag">{{ pick.unconfirmed?.length ? '일부 조건 확인' : '후기 기반 추천' }}</span>
                <span class="rg-meta">대회 후기 {{ pick.reviewCount }}건</span>
              </div>
              <h3>{{ index + 1 }}. {{ pick.name }}</h3>
              <p class="rg-meta">{{ [formatShortDate(pick.startDate), pick.region].filter(Boolean).join(' · ') }}</p>
              <p v-if="pick.reviewCount <= 2" class="rg-meta">소수의 참가 후기를 참고했어요.</p>
              <strong>추천 이유</strong>
              <ul><li v-for="reason in pick.reasons" :key="reason">{{ reason }}</li></ul>
              <template v-if="pick.cautions?.length">
                <strong>참가 전 참고할 점</strong>
                <ul><li v-for="point in pick.cautions" :key="point">{{ point }}</li></ul>
              </template>
              <p v-if="pick.unconfirmed?.length" class="rg-meta">
                긍정적인 평가를 확인하지 못한 항목 · {{ pick.unconfirmed.join(', ') }}
              </p>
              <div class="rg-card-actions">
                <RouterLink class="rg-detail-link" :to="`/marathons/${pick.marathonId}`">대회 상세 보기 →</RouterLink>
                <RouterLink class="rg-detail-link" :to="`/marathons/${pick.marathonId}/reviews`">전체 리뷰 보기 →</RouterLink>
              </div>
            </article>
          </div>

          <div v-else-if="showingReviews" class="rg-result-state">
            <article v-for="{ marathon, reviews, message } in reviewCards"
              :key="marathon.marathonId" class="rg-guide-card rg-featured rg-review">
              <h3>
                <RouterLink class="rg-card-title-link" :to="`/marathons/${marathon.marathonId}`">
                  {{ marathon.name }}
                </RouterLink>
              </h3>
              <p class="rg-meta">{{ [formatShortDate(marathon.eventDate), marathon.location].filter(Boolean).join(' · ') }}</p>
              <p v-if="!reviews">{{ message || '리뷰 요약을 불러오지 못했어요.' }}</p>
              <p v-else-if="!reviews.reviewCount">아직 분석할 러너 후기가 없어요.</p>
              <template v-else>
                <p>{{ reviews.summary }}</p>
                <p v-if="reviews.reviewCount <= 2" class="rg-meta">후기 {{ reviews.reviewCount }}건을 바탕으로 한 소수의 의견이에요.</p>
                <div v-for="(label, key) in opinionLabels" :key="key">
                  <template v-if="reviews[key]?.length">
                    <strong>{{ label }}</strong>
                    <ul><li v-for="point in reviews[key]" :key="point">{{ point }}</li></ul>
                  </template>
                </div>
              </template>
              <div class="rg-card-actions">
                <RouterLink class="rg-detail-link" :to="`/marathons/${marathon.marathonId}`">대회 상세 보기 →</RouterLink>
                <RouterLink class="rg-detail-link" :to="`/marathons/${marathon.marathonId}/reviews`">전체 리뷰 보기 →</RouterLink>
              </div>
            </article>
          </div>

          <div v-else-if="recommendations.length > 0" class="rg-result-state">
            <div class="rg-card-list">
              <article
                v-for="(item, index) in recommendations"
                :key="`${item.marathonId}-${item.courseId ?? index}`"
                class="rg-guide-card"
                :class="{ 'rg-featured': index === 0 }"
              >
                <div class="rg-card-top">
                  <span class="rg-tag">{{ cardTag(item, index) }}</span>
                  <span v-if="shouldShowCardPrice(item)" class="rg-price">
                    {{ formatPrice(item.price) }}
                  </span>
                </div>
                <h3>
                  <RouterLink
                    class="rg-card-title-link"
                    :to="`/marathons/${item.marathonId}`"
                  >
                    {{ index + 1 }}. {{ item.name }}
                  </RouterLink>
                </h3>
                <p v-if="cardMeta(item)" class="rg-meta">{{ cardMeta(item) }}</p>
                <div class="rg-card-actions">
                  <RouterLink
                    class="rg-detail-link"
                    :to="`/marathons/${item.marathonId}`"
                  >
                    {{ isCourseMode ? '대회 상세 보기 →' : '전체 종목·상세 보기 →' }}
                  </RouterLink>
                </div>
              </article>
            </div>
          </div>

          <div v-else-if="lastExchange && appliedCriteria" class="rg-result-state">
            <div class="rg-empty">
              <strong>조건에 맞는 대회를 찾지 못했어요</strong>
              <p>지역, 개최일, 코스, 참가비 조건을 조금 넓혀 다시 물어보세요.</p>
            </div>

            <div class="rg-guide-note">
              <p>다른 러너들이 남긴 대회 후기를 둘러볼 수도 있어요.</p>
              <RouterLink class="rg-community-link" to="/community">
                커뮤니티에서 러너 후기 보기 →
              </RouterLink>
            </div>
          </div>

          <div v-else-if="lastExchange" class="rg-result-state">
            <div class="rg-empty">
              가이드의 답변을 확인하고 궁금한 점을 더 물어보세요.
            </div>

            <div class="rg-criteria-box">
              <p class="rg-criteria-title">이렇게 물어보세요</p>
              <dl class="rg-criteria-list">
                <div v-for="item in guideCriteria" :key="item.label">
                  <dt>{{ item.label }}</dt>
                  <dd>{{ item.text }}</dd>
                </div>
              </dl>
            </div>
          </div>

          <div v-else-if="errorMessage" class="rg-result-state">
            <div class="rg-empty rg-empty-error">
              <strong>답변을 받지 못했어요</strong>
              <p>입력한 질문은 그대로 남아 있어요. 잠시 후 다시 시도해 주세요.</p>
            </div>
          </div>

          <div v-else class="rg-result-state">
            <div class="rg-empty">
              질문에 따라 추천 대회, 후기 요약, 비교표가 여기에 표시돼요.
            </div>

            <div class="rg-criteria-box">
              <p class="rg-criteria-title">이렇게 물어보세요</p>
              <dl class="rg-criteria-list">
                <div v-for="item in guideCriteria" :key="item.label">
                  <dt>{{ item.label }}</dt>
                  <dd>{{ item.text }}</dd>
                </div>
              </dl>
            </div>
          </div>
        </aside>
      </div>

      <footer class="rg-book-bottom">
        <span>{{ PAGE_TITLE }}</span>
        <span>Race Guide</span>
      </footer>
    </main>
  </div>
</template>

<style scoped>
.rg-shell {
  --rg-ink: #19191a;
  --rg-paper: #faf9f7;
  --rg-line: #d9d8d6;
  --rg-muted: #555453;
  --rg-red: #d50818;
  --rg-red-deep: #b81120;
  --rg-dark: #19191a;

  min-height: 100vh;
  padding-bottom: 52px;
  color: var(--rg-ink);
  font: 15px/1.55 'Noto Sans KR', 'DM Sans', 'Segoe UI', 'Malgun Gothic', sans-serif;
  background: radial-gradient(ellipse at 50% -10%, #363639, #242426 62%, #1d1d1f);
}

.rg-shell *,
.rg-shell *::before,
.rg-shell *::after {
  box-sizing: border-box;
}

.rg-shell button:focus-visible,
.rg-shell textarea:focus-visible,
.rg-shell a:focus-visible {
  outline: 2px solid var(--rg-red-deep);
  outline-offset: 2px;
}

.rg-header {
  background: transparent;
  color: #faf9f7;
}

.rg-nav {
  max-width: 1120px;
  margin: 0 auto;
  padding: 18px 24px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 20px;
}

.rg-brand {
  font-size: 24px;
  font-weight: 900;
  letter-spacing: -0.08em;
  color: #faf9f7;
  display: inline-flex;
  align-items: baseline;
  gap: 9px;
  white-space: nowrap;
}

.rg-brand i {
  color: #ff5963;
  font: italic 14px Georgia, serif;
  letter-spacing: 0;
}

.rg-links {
  display: flex;
  align-items: center;
  gap: 20px;
  font-size: 13px;
}

.rg-links a {
  color: #ecebe9;
  border-bottom: 1px solid #747478;
  padding-bottom: 2px;
  transition: color 0.15s ease, border-color 0.15s ease;
}

.rg-links a:hover {
  color: #ff6972;
  border-color: #ff6972;
}

.rg-current {
  color: #faf9f7;
  font-size: 13px;
  font-weight: 800;
  border-bottom: 2px solid var(--rg-red);
  padding-bottom: 2px;
  white-space: nowrap;
}

.rg-book {
  position: relative;
  isolation: isolate;
  max-width: 1072px;
  width: calc(100% - 42px);
  margin: 4px auto 0;
  padding: 25px 28px 22px;
  background: var(--rg-paper);
  border-radius: 3px;
  box-shadow:
    0 0 0 7px #131315,
    0 0 0 8px #515155,
    0 17px 0 -5px #aaa8a3,
    0 27px 43px #080809bd;
}

.rg-hero {
  display: grid;
  grid-template-columns: minmax(0, 1fr) auto;
  align-items: center;
  gap: 17px;
  padding: 24px 14px;
  border-top: 2px solid var(--rg-red);
  border-bottom: 1px solid var(--rg-line);
}

.rg-hero-copy p,
.rg-hero-copy h1 {
  margin: 0;
}

.rg-eyebrow {
  color: var(--rg-red-deep);
  font: italic 22px Georgia, serif;
}

.rg-hero-copy h1 {
  font-size: clamp(30px, 5vw, 52px);
  font-weight: 900;
  letter-spacing: -0.08em;
  line-height: 1.15;
  margin: 8px 0 10px;
  color: var(--rg-ink);
  word-break: keep-all;
}

.rg-hero-desc {
  color: var(--rg-muted);
  font-size: 14px;
  word-break: keep-all;
}

.rg-seal {
  display: grid;
  place-content: center;
  width: 82px;
  aspect-ratio: 1;
  margin: 5px;
  border: 2px solid var(--rg-red-deep);
  outline: 1px dotted var(--rg-red-deep);
  outline-offset: 4px;
  border-radius: 50%;
  color: var(--rg-red-deep);
  transform: rotate(-11deg);
  font: italic 17px/1.05 Georgia, serif;
  text-align: center;
  user-select: none;
}

.rg-bookmarks {
  display: flex;
  align-items: flex-end;
  gap: 12px;
  margin-top: 14px;
  padding: 0 2px;
}

.rg-bookmarks-label {
  flex: none;
  padding-bottom: 9px;
  font-size: 11px;
  font-weight: 800;
  letter-spacing: 0.04em;
  color: var(--rg-muted);
}

.rg-bookmark-list {
  display: flex;
  align-items: flex-end;
  gap: 6px;
  flex-wrap: wrap;
  flex: 1;
  min-width: 0;
}

.rg-bookmark-tab {
  position: relative;
  display: inline-flex;
  align-items: center;
  background: #efede8;
  border: 1px solid #d5d2cc;
  border-bottom: 0;
  border-radius: 3px 3px 0 0;
  color: var(--rg-muted);
  transition: background 0.15s ease, color 0.15s ease, border-color 0.15s ease;
}

.rg-bookmark-tab:hover {
  background: #f7f1f0;
  color: var(--rg-ink);
}

.rg-bookmark-tab.is-active {
  background: #fefdfb;
  color: var(--rg-ink);
  border-color: #c9c7c4;
  border-top: 2px solid var(--rg-red);
  margin-bottom: -1px;
  padding-bottom: 1px;
  z-index: 1;
}

.rg-bookmark-btn {
  display: inline-flex;
  align-items: center;
  gap: 7px;
  padding: 7px 8px 8px 10px;
  border: 0;
  background: transparent;
  color: inherit;
  font-size: 12px;
  font-weight: 700;
  white-space: nowrap;
}

.rg-ribbon {
  width: 8px;
  height: 12px;
  flex: none;
  background: #c9a7aa;
  clip-path: polygon(0 0, 100% 0, 100% 100%, 50% 72%, 0 100%);
  transition: background 0.15s ease;
}

.rg-bookmark-tab.is-active .rg-ribbon {
  background: var(--rg-red);
}

.rg-bookmark-title {
  max-width: 150px;
  overflow: hidden;
  text-overflow: ellipsis;
}

.rg-bookmark-count {
  font-size: 10px;
  font-weight: 800;
  color: var(--rg-red-deep);
  background: #f7e9ea;
  padding: 1px 5px;
  border-radius: 2px;
  font-variant-numeric: tabular-nums;
}

.rg-bookmark-close {
  border: 0;
  background: transparent;
  color: #8a8682;
  padding: 6px 8px 7px 2px;
  font-size: 14px;
  line-height: 1;
}

.rg-bookmark-close:hover:enabled {
  color: var(--rg-red);
}

.rg-bookmark-new {
  padding: 7px 11px 8px;
  background: transparent;
  border: 1px dashed #c8c4be;
  border-bottom: 0;
  border-radius: 3px 3px 0 0;
  color: var(--rg-muted);
  font-size: 12px;
  font-weight: 700;
  white-space: nowrap;
  transition: background 0.15s ease, color 0.15s ease, border-color 0.15s ease;
}

.rg-bookmark-new:hover:enabled {
  background: #f7f1f0;
  border-color: #d0a8ac;
  color: var(--rg-red-deep);
}

.rg-bookmark-new.is-active {
  background: #fefdfb;
  border-style: solid;
  border-color: #c9c7c4;
  border-top: 2px solid var(--rg-red);
  color: var(--rg-red-deep);
  margin-bottom: -1px;
  padding-bottom: 9px;
  z-index: 1;
}

.rg-bookmarks + .rg-grid {
  margin-top: 0;
}

.rg-grid {
  display: grid;
  grid-template-columns: minmax(0, 1.18fr) minmax(0, 1fr);
  margin-top: 16px;
  border-block: 1px solid var(--rg-line);
}

.rg-panel {
  min-width: 0;
}

.rg-chat {
  display: flex;
  flex-direction: column;
  min-height: 460px;
  background: linear-gradient(90deg, #fefdfb 0 95%, #efeeeb);
  border-right: 1px solid #c9c7c4;
}

.rg-panel-head {
  padding: 18px 22px;
  border-bottom: 1px solid #e6e4e0;
  display: flex;
  align-items: center;
  gap: 11px;
}

.rg-mark {
  display: grid;
  place-items: center;
  width: 35px;
  height: 35px;
  flex: none;
  background: var(--rg-red-deep);
  color: #fff;
  border-radius: 2px;
  font-style: italic;
  font-family: Arial, sans-serif;
  font-weight: 900;
  letter-spacing: -0.06em;
  padding-right: 2px;
}

.rg-panel-title {
  min-width: 0;
}

.rg-panel-title h2 {
  margin: 0;
  font-size: 17px;
  font-weight: 800;
  letter-spacing: -0.04em;
  color: var(--rg-ink);
}

.rg-panel-title small {
  color: var(--rg-muted);
  font-size: 12px;
}

.rg-reset-btn {
  margin-left: auto;
  padding: 5px 10px;
  background: #fff;
  border: 1px solid var(--rg-line);
  border-radius: 2px;
  color: var(--rg-muted);
  font-size: 12px;
  font-weight: 700;
  white-space: nowrap;
}

.rg-reset-btn:hover:enabled {
  border-color: var(--rg-red-deep);
  color: var(--rg-red-deep);
  background: #f8f2f1;
}

.rg-chat-body {
  padding: 20px 22px;
  display: flex;
  flex-direction: column;
  gap: 12px;
  flex: 1;
  max-height: 430px;
  overflow-y: auto;
  overscroll-behavior: contain;
}

.rg-reply,
.rg-question {
  margin: 0;
  padding: 12px 15px;
  max-width: 94%;
  font-size: 14px;
  line-height: 1.62;
  white-space: pre-wrap;
  overflow-wrap: anywhere;
  word-break: keep-all;
}

.rg-reply p,
.rg-question p {
  margin: 0;
}

.rg-reply {
  align-self: flex-start;
  background: #f2eeeb;
  border-left: 2px solid var(--rg-red);
  color: var(--rg-ink);
}

.rg-question {
  align-self: flex-end;
  background: #252527;
  color: #fff;
}

.rg-loading {
  display: inline-flex;
  align-items: center;
  gap: 9px;
  color: var(--rg-muted);
}

.rg-dots {
  display: inline-flex;
  gap: 4px;
}

.rg-dots i {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: var(--rg-red-deep);
  opacity: 0.35;
  animation: rg-pulse 1.1s infinite ease-in-out;
}

.rg-dots i:nth-child(2) {
  animation-delay: 0.18s;
}

.rg-dots i:nth-child(3) {
  animation-delay: 0.36s;
}

@keyframes rg-pulse {
  0%, 80%, 100% {
    opacity: 0.28;
    transform: scale(0.9);
  }
  40% {
    opacity: 1;
    transform: scale(1.1);
  }
}

.rg-examples {
  display: flex;
  gap: 7px;
  flex-wrap: wrap;
}

.rg-examples button {
  border: 1px solid var(--rg-line);
  background: #fff;
  border-radius: 2px;
  padding: 7px 11px;
  font-size: 12px;
  font-weight: 600;
  color: var(--rg-ink);
  transition: background 0.15s ease, border-color 0.15s ease;
}

.rg-examples button:hover:enabled {
  background: #f5edec;
  border-color: #d0a8ac;
}

.rg-error {
  margin: 0 22px 12px;
  padding: 10px 12px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  background: #fdf2f2;
  border: 1px solid #e6b8bc;
  border-left: 3px solid var(--rg-red);
  color: #8c111d;
  font-size: 13px;
}

.rg-error p {
  margin: 0;
  word-break: keep-all;
}

.rg-retry-btn {
  flex: none;
  padding: 5px 10px;
  background: #fff;
  border: 1px solid #c98a90;
  border-radius: 2px;
  color: #8c111d;
  font-size: 12px;
  font-weight: 700;
}

.rg-retry-btn:hover:enabled {
  background: #f8e5e7;
}

.rg-composer {
  padding: 0 22px 18px;
}

.rg-input-box {
  display: flex;
  align-items: flex-end;
  gap: 10px;
  padding: 7px 8px 7px 12px;
  background: #fff;
  border: 1px solid #bab8b4;
  border-radius: 2px;
  transition: border-color 0.15s ease;
}

.rg-input-box:focus-within {
  border-color: var(--rg-red-deep);
}

.rg-input-box.is-disabled {
  background: #f4f3f0;
}

.rg-input-box textarea {
  border: 0;
  min-width: 0;
  flex: 1;
  padding: 3px 0;
  resize: none;
  outline: 0;
  font: inherit;
  font-size: 14px;
  line-height: 1.5;
  color: var(--rg-ink);
  background: transparent;
}

.rg-input-box textarea::placeholder {
  color: #807d7a;
}

.rg-input-box button {
  flex: none;
  border: 0;
  border-radius: 2px;
  background: var(--rg-red-deep);
  color: #fff;
  padding: 9px 15px;
  font-size: 13px;
  font-weight: 700;
  white-space: nowrap;
  transition: background 0.15s ease;
}

.rg-input-box button:hover:enabled {
  background: var(--rg-red);
}

.rg-input-box button:disabled {
  background: #ccc8c4;
  color: #6b6865;
  opacity: 1;
}

.rg-composer-meta {
  display: flex;
  justify-content: space-between;
  align-items: baseline;
  gap: 10px;
  margin-top: 7px;
}

.rg-hint,
.rg-counter {
  color: var(--rg-muted);
  font-size: 12px;
}

.rg-counter {
  flex: none;
  font-variant-numeric: tabular-nums;
}

.rg-counter.is-limit {
  color: var(--rg-red-deep);
  font-weight: 700;
}

.rg-results {
  padding: 20px 22px;
  background: linear-gradient(90deg, #eae9e6, var(--rg-paper) 6%);
  display: flex;
  flex-direction: column;
}

.rg-results-head {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  gap: 10px;
  padding-bottom: 10px;
  margin-bottom: 14px;
  border-bottom: 1px solid var(--rg-line);
}

.rg-results-head h2 {
  margin: 0;
  font-size: 17px;
  font-weight: 800;
  letter-spacing: -0.04em;
}

.rg-results-head small {
  color: var(--rg-muted);
  font-size: 12px;
}

.rg-status-pill {
  font-weight: 800;
  font-size: 12px;
  color: var(--rg-muted);
  padding: 3px 8px;
  border: 1px solid var(--rg-line);
  border-radius: 2px;
  white-space: nowrap;
}

.rg-status-pill.is-active {
  color: var(--rg-red-deep);
  border-color: #d9a4a9;
  background: #f9eff0;
}

.rg-result-state {
  display: flex;
  flex-direction: column;
  gap: 14px;
  flex: 1;
}

.rg-empty {
  padding: 28px 16px;
  border: 1px dashed #bdbab4;
  text-align: center;
  color: var(--rg-muted);
  font-size: 14px;
  line-height: 1.6;
  background: rgba(255, 255, 255, 0.45);
}

.rg-empty-error strong {
  display: block;
  color: var(--rg-red-deep);
  margin-bottom: 6px;
}

.rg-empty-error p {
  margin: 0;
  font-size: 13px;
}

.rg-criteria-box {
  padding: 15px;
  border-top: 1px solid var(--rg-line);
  border-bottom: 1px solid var(--rg-line);
  background: #f6f4f0;
}

.rg-criteria-title {
  margin: 0 0 10px;
  font-size: 12px;
  font-weight: 800;
  color: var(--rg-red-deep);
  letter-spacing: 0.02em;
}

.rg-criteria-list {
  margin: 0;
  display: grid;
  gap: 8px;
}

.rg-criteria-list div {
  display: grid;
  grid-template-columns: 56px 1fr;
  gap: 8px;
  font-size: 13px;
}

.rg-criteria-list dt {
  font-weight: 800;
  color: var(--rg-ink);
}

.rg-criteria-list dd {
  margin: 0;
  color: var(--rg-muted);
  word-break: keep-all;
}

.rg-card-list {
  display: flex;
  flex-direction: column;
  gap: 9px;
  max-height: 490px;
  overflow-y: auto;
  overscroll-behavior: contain;
  padding-right: 2px;
}

.rg-guide-card {
  padding: 13px 15px;
  border-bottom: 1px solid var(--rg-line);
}

.rg-featured {
  border-left: 2px solid var(--rg-red);
  background: #f2eeeb;
}

.rg-card-top {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 8px;
}

.rg-tag {
  display: inline-block;
  font-size: 11px;
  font-weight: 800;
  color: var(--rg-red-deep);
}

.rg-price {
  flex: none;
  font-size: 12px;
  font-weight: 800;
  color: var(--rg-ink);
  font-variant-numeric: tabular-nums;
}

.rg-guide-card h3 {
  margin: 5px 0 4px;
  font-size: 15px;
  font-weight: 800;
  letter-spacing: -0.03em;
  color: var(--rg-ink);
  word-break: keep-all;
}

.rg-card-title-link:hover {
  color: var(--rg-red-deep);
  text-decoration: underline;
  text-underline-offset: 3px;
}

.rg-meta {
  margin: 0;
  font-size: 12px;
  color: var(--rg-muted);
}

.rg-card-actions {
  margin-top: 9px;
}

.rg-compare {
  overflow: auto;
  max-height: 65vh;
  border-bottom: 1px solid var(--rg-line);
}
.rg-compare table {
  width: 100%;
  border-spacing: 0;
  font-size: 13px;
  line-height: 1.55;
  text-align: left;
  word-break: keep-all;
  overflow-wrap: anywhere;
}
.rg-compare :is(th, td) {
  padding: 10px 8px;
  border-bottom: 1px solid var(--rg-line);
  vertical-align: top;
}
.rg-compare th {
  position: sticky;
  background: #f2eeeb;
  left: 0;
  min-width: 72px;
}
.rg-compare thead th {
  top: 0;
  z-index: 1;
  color: var(--rg-red-deep);
}
.rg-compare thead th:first-child { z-index: 2; }
.rg-compare thead th:not(:first-child) { left: auto; min-width: 145px; }
.rg-compare-count td { font-weight: 800; }
.rg-compare ul { padding-left: 14px; margin: 0; }
.rg-compare li + li { margin-top: 6px; }
.rg-compare [data-rating="긍정"] { color: #196349; font-weight: 700; }
.rg-compare [data-rating="아쉬움"] { color: var(--rg-red-deep); font-weight: 700; }

.rg-review {
  font-size: 14px;
  line-height: 1.65;
  overflow-wrap: anywhere;
}

.rg-review ul {
  margin: 4px 0 12px;
  padding-left: 18px;
}

.rg-review .rg-card-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 8px 16px;
  padding-top: 12px;
  border-top: 1px solid var(--rg-line);
}

.rg-detail-link {
  display: inline-block;
  font-size: 12px;
  font-weight: 800;
  color: var(--rg-red-deep);
  border-bottom: 1px solid #dca4aa;
  padding-bottom: 1px;
}

.rg-detail-link:hover {
  color: var(--rg-red);
  border-color: var(--rg-red);
}

.rg-guide-text {
  margin: 0;
  font-size: 13.5px;
  line-height: 1.65;
  color: #32302f;
  white-space: pre-wrap;
  overflow-wrap: anywhere;
  word-break: keep-all;
}

.rg-guide-note {
  padding: 12px 14px;
  border: 1px solid var(--rg-line);
  background: #fff;
  font-size: 12px;
  color: var(--rg-muted);
  line-height: 1.6;
}

.rg-guide-note p {
  margin: 0 0 10px;
  word-break: keep-all;
}

.rg-community-link {
  display: inline-block;
  color: var(--rg-red-deep);
  font-size: 12px;
  font-weight: 800;
  border-bottom: 1px solid #dca4aa;
  padding-bottom: 1px;
}

.rg-community-link:hover {
  color: var(--rg-red);
  border-color: var(--rg-red);
}

.rg-book-bottom {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-top: 14px;
  padding: 0 4px;
  color: var(--rg-muted);
  font-size: 12px;
}

.rg-book-bottom span:last-child {
  font: italic 12px Georgia, serif;
  color: var(--rg-red-deep);
}

@media (max-width: 760px) {
  .rg-nav {
    padding: 14px 16px;
    gap: 12px;
  }

  .rg-brand {
    font-size: 20px;
  }

  .rg-brand i {
    display: none;
  }

  .rg-links {
    gap: 12px;
    font-size: 12px;
  }

  .rg-book {
    width: calc(100% - 26px);
    padding: 14px;
    box-shadow:
      0 0 0 4px #131315,
      0 13px 32px #080809b0;
  }

  .rg-hero {
    padding: 16px 4px;
  }

  .rg-eyebrow {
    font-size: 17px;
  }

  .rg-hero-desc {
    font-size: 13px;
  }

  .rg-seal {
    width: 58px;
    font-size: 12px;
  }

  .rg-bookmarks {
    flex-direction: column;
    align-items: stretch;
    gap: 6px;
    margin-top: 12px;
  }

  .rg-bookmarks-label {
    padding-bottom: 0;
  }

  .rg-bookmark-list {
    flex-wrap: nowrap;
    overflow-x: auto;
    padding-bottom: 2px;
  }

  .rg-bookmark-tab,
  .rg-bookmark-new {
    flex: none;
  }

  .rg-grid {
    grid-template-columns: 1fr;
  }

  .rg-chat {
    min-height: 360px;
    border-right: 0;
    border-bottom: 1px solid #c9c7c4;
    background: var(--rg-paper);
  }

  .rg-panel-head,
  .rg-chat-body,
  .rg-composer {
    padding-left: 14px;
    padding-right: 14px;
  }

  .rg-error {
    margin-left: 14px;
    margin-right: 14px;
  }

  .rg-results {
    padding: 16px 14px;
    background: var(--rg-paper);
  }

  .rg-composer-meta {
    flex-direction: column;
    gap: 4px;
  }
}
</style>
