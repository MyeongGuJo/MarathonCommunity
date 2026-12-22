<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { RouterLink } from 'vue-router'
import { authState, chatHistoryRequest, marathonChatRequest, runningPreferencesRequest } from '../services/api'
import { statusDisplay } from '../services/raceStatus'
import { courseNames, ratingFields } from '../services/reviewRating'
import { renderMarkdown } from '../services/markdown'

const MAX_LENGTH = 500
const MAX_BOOKMARKS = 8
const PAGE_TITLE = '런슐랭 가이드'
const memberId = authState.member?.id
const STORAGE_KEY = 'runchelin:ai-chat:v2'
const profile = ref(null)
const profileFailed = ref(false)
const personalQuestion = '내 러닝 취향과 지난 대회 평가로 추천해줘'
const profileLabel = computed(() => {
  const p = profile.value
  if (!p) return ''
  const experience = { NEW: '러닝 입문', UNDER_YEAR: '1년 미만', ONE_TO_THREE: '1~3년', THREE_PLUS: '3년 이상' }[p.experience]
  const goal = { FINISH: '완주하기', RECORD: '기록 도전', TRAVEL: '달리는 여행' }[p.goal]
  return [experience, p.preferredRegion || '전국', courseNames[p.courseType], goal,
    ...ratingFields.filter(f => p[f.key]).map(f => f.label)].filter(Boolean).join(' · ')
})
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
  if (recommendations.value[0]?.match) return '내 취향 추천'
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
  if (recommendations.value[0]?.match) return '선호 지역·거리와 지난 회차 평가를 반영했어요.'
  if (appliedCriteria.value) {
    return formatAppliedCriteria(appliedCriteria.value) || '요청하신 조건에 맞는 대회'
  }
  if (lastExchange.value) return '같은 책갈피에서 이어서 질문할 수 있어요.'
  return '대회 추천 · 후기 요약 · 대회 비교'
})

function cardTag(item, index) {
  const prefix = index === 0 ? '가이드 추천' : ''
  if (isCourseMode.value || item.match) {
    const label = item.courseName || formatCourseType(item.courseType) || '종목 미정'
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
  return !!item.match || isCourseMode.value || hasPriceFilter.value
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
  if (!memberId) target.title = makeBookmarkTitle(target.lastExchange, target.messages[0]?.text)
}

function ensureActiveBookmark(firstQuestion) {
  if (activeBookmarkId.value) {
    syncActiveBookmarkSnapshot()
    return
  }
  const id = memberId ? lastExchange.value.conversationId : `bm-${Date.now()}-${nextBookmarkSeq++}`
  const created = {
    id,
    title: memberId ? [...firstQuestion].slice(0, 20).join("") : makeBookmarkTitle(lastExchange.value, firstQuestion),
    messages: messages.value.map((msg) => ({ ...msg })),
    lastExchange: lastExchange.value
      ? {
          ...lastExchange.value,
          recommendations: [...lastExchange.value.recommendations],
        }
      : null,
  }
  bookmarks.value = [created, ...bookmarks.value]
  if (!memberId) bookmarks.value = bookmarks.value.slice(0, MAX_BOOKMARKS)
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
    if (memberId) return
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
  if (authState.member) return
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

const menu = ref(null)
const closed = ref([])
const tabs = computed(() => {
  const visible = bookmarks.value.filter(item => !closed.value.includes(item.id))
  const active = visible.find(item => item.id === activeBookmarkId.value)
  return active && visible.indexOf(active) >= 3 ? [active, ...visible.slice(0, 2)] : visible.slice(0, 3)
})

function groupLabel(time) {
  if (!time) return '이번 세션'
  const today = new Date()
  today.setHours(0, 0, 0, 0)
  if (time >= today.getTime()) return '오늘'
  today.setDate(today.getDate() - 1)
  if (time >= today.getTime()) return '어제'
  return new Date(time).toLocaleDateString('ko-KR')
}

async function editRoom(item, remove) {
  if (pending.value) return
  const title = remove ? null : window.prompt('책갈피 이름을 입력하세요 (최대 80자)', item.title)?.trim()
  if (remove ? !window.confirm('이 대화를 영구 삭제할까요?') : !title || title === item.title) return
  if (title?.length > 80) return window.alert('80자 이하로 입력해 주세요.')
  pending.value = true
  try {
    await chatHistoryRequest(item.id, remove ? 'DELETE' : 'POST', title)
    if (remove) {
      bookmarks.value = bookmarks.value.filter(room => room.id !== item.id)
      if (activeBookmarkId.value === item.id) clearActive()
    } else item.title = title
  } catch {
    window.alert('책갈피를 변경하지 못했어요. 다시 시도해 주세요.')
  } finally {
    pending.value = false
  }
}

if (!memberId) {
  restoreConversation()
  watch([bookmarks, activeBookmarkId, question], persistConversation, { deep: true })
}
onMounted(async () => {
  document.title = PAGE_TITLE
  const comparison = window.history.state?.pickComparison
  if (memberId) {
    pending.value = true
    try {
      bookmarks.value = await chatHistoryRequest()
    } catch {
      errorMessage.value = '책갈피를 불러오지 못했어요. 새로고침해 주세요.'
    } finally {
      pending.value = false
    }
    const resume = bookmarks.value.find(item => item.id === authState.resumeChat)
    authState.resumeChat = null
    if (!comparison && bookmarks.value.length) await selectBookmark(resume?.id ?? bookmarks.value[0].id)
  }
  if (comparison) {
    window.history.replaceState({ ...window.history.state, pickComparison: null }, '')
    resetConversation()
    sendQuestion(comparison.message, comparison.ids)
  }
  if (memberId) {
    runningPreferencesRequest().then(data => {
      profile.value = Object.keys(data).length ? data : null
    }).catch(() => { profileFailed.value = true })
  }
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

let failedComparison = null
async function sendQuestion(rawText, comparisonIds) {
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
  const ids = comparisonIds || (failedComparison?.message === trimmed ? failedComparison.ids : null)
  failedComparison = null

  const userMessageId = nextMessageId++
  messages.value.push({
    id: userMessageId,
    role: 'user',
    text: trimmed,
  })
  question.value = ''
  await scrollChatToBottom()

  try {
    const data = ids
      ? await marathonChatRequest(trimmed, undefined, false, ids)
      : memberId && trimmed === personalQuestion
      ? await marathonChatRequest(trimmed, lastExchange.value?.conversationId, true)
      : await marathonChatRequest(trimmed, lastExchange.value?.conversationId)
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
    const room = bookmarks.value.find(item => item.id === activeBookmarkId.value)
    if (memberId) {
      room.updatedAt = Date.now()
      bookmarks.value = [room, ...bookmarks.value.filter(item => item !== room)]
    }
    await scrollChatToBottom()
  } catch (error) {
    messages.value = messages.value.filter((msg) => msg.id !== userMessageId)
    if (ids) failedComparison = { message: trimmed, ids }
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
  if (menu.value) menu.value.open = false
  if (pending.value || activeBookmarkId.value === id) return
  const target = bookmarks.value.find((item) => item.id === id)
  if (!target) return
  failedComparison = null
  if (memberId) {
    pending.value = true
    try {
      const { turns, response } = await chatHistoryRequest(id)
      target.messages = sanitizeMessages(turns.flatMap(turn => [
        { role: 'user', text: turn.question }, { role: 'assistant', text: turn.answer },
      ]))
      target.lastExchange = sanitizeExchange({ ...response, question: turns.at(-1)?.question })
    } catch {
      errorMessage.value = '대화를 불러오지 못했어요. 다시 시도해 주세요.'
      return
    } finally {
      pending.value = false
    }
  }
  closed.value = closed.value.filter(value => value !== id)
  activeBookmarkId.value = target.id
  errorMessage.value = ''
  lastFailedQuestion.value = ''
  question.value = ''
  loadBookmarkIntoView(target)
  await scrollChatToBottom()
}

function removeBookmark(id) {
  if (pending.value) return
  closed.value.push(id)
  if (activeBookmarkId.value === id) clearActive()
}

function resetConversation() {
  if (pending.value) return
  clearActive()
}

function clearActive() {
  failedComparison = null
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
  <div class="rg-atlas">
    <div class="guide-head">
      <div>
        <div class="kicker">Race Guide</div>
        <h1 id="hero-title">{{ PAGE_TITLE }}</h1>
        <p>나에게 맞는 대회를 찾고, 러너들의 후기를 바탕으로 여러 대회를 비교해 보세요.</p>
      </div>
      <div class="seal" aria-hidden="true">AI<br />Guide</div>
    </div>

    <nav
      v-if="bookmarks.length > 0"
      class="rg-bookmarks"
      aria-label="대화 책갈피"
    >
      <span class="rg-bookmarks-label">책갈피</span>
      <div class="rg-bookmark-list" role="tablist" aria-label="저장된 대화">
        <div
          v-for="bookmark in tabs"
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
      <RouterLink v-if="!memberId" class="rg-login" to="/account?redirect=/ai-chat">
        로그인하면 대화가 자동 저장돼요 ↗
      </RouterLink>
      <details ref="menu" class="rg-history" @keydown.esc="menu.open = false"
        @focusout="e => { if (e.relatedTarget && !menu.contains(e.relatedTarget)) menu.open = false }">
        <summary>책갈피 모음 ({{ bookmarks.length }}) ▾</summary>
        <div class="rg-library">
          <p v-if="!bookmarks.length">아직 대화가 없어요.</p>
          <template v-for="(item, i) in bookmarks" :key="item.id">
            <strong v-if="!i || groupLabel(item.updatedAt) !== groupLabel(bookmarks[i-1].updatedAt)">
              {{ groupLabel(item.updatedAt) }}
            </strong>
            <div class="rg-entry">
              <button :disabled="pending" :title="item.title" @click="selectBookmark(item.id)">{{ item.title }}</button>
              <button v-if="memberId" :disabled="pending" @click="editRoom(item, false)">수정</button>
              <button v-if="memberId" :disabled="pending" @click="editRoom(item, true)">삭제</button>
            </div>
          </template>
        </div>
      </details>
    </nav>

    <div class="spread rg-spread">
      <section class="rg-chat" aria-labelledby="chat-title">
        <div class="guide-title rg-chat-head">
          <i aria-hidden="true">R</i>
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
          <p class="note rg-reply">
            어떤 대회가 궁금하세요? 원하는 조건을 알려주시거나 비교할 대회 이름을 적어 주세요.
          </p>

          <div v-if="memberId" class="rg-personal">
            <template v-if="profile">
              <p>{{ profileLabel }}</p>
              <button type="button" class="btn primary" :disabled="pending" @click="sendQuestion(personalQuestion)">
                내 취향으로 추천받기 ↗
              </button>
              <RouterLink to="/account">취향 수정</RouterLink>
            </template>
            <RouterLink v-else to="/account">
              {{ profileFailed ? '러닝 취향 확인하기' : '러닝 취향 설정하고 추천받기' }} ↗
            </RouterLink>
          </div>
          <div v-else class="rg-personal">
            <RouterLink :to="{ path: '/account', query: { redirect: '/ai-chat' } }">로그인하고 내 취향으로 추천받기 ↗</RouterLink>
          </div>
          <div class="chips rg-examples" aria-label="예시 질문">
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
            :class="msg.role === 'user' ? 'user rg-question' : 'note rg-reply'"
          >
            <p v-if="msg.role === 'user'">{{ msg.text }}</p>
            <div v-else class="rg-markdown" v-html="renderMarkdown(msg.text)"></div>
          </div>

          <div v-if="pending" class="note rg-reply rg-loading" aria-busy="true">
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
            <button type="submit" class="btn primary" :disabled="isSendDisabled">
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

      <section class="rg-results" aria-labelledby="results-title">
        <div class="guide-title rg-results-head">
          <div>
            <h2 id="results-title">{{ resultTitle }}</h2>
            <small>{{ resultSubtitle }}</small>
          </div>
          <span
            class="rg-status-pill"
            :class="{ 'is-active': showingReviews || reviewPicks?.length || recommendations.length > 0 }"
          >
            {{ resultBadgeText }}
          </span>
        </div>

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
                  <td v-for="{ marathon } in reviewCards" :key="marathon.marathonId">
                    {{ formatShortDate(marathon.eventDate) || '미정' }}
                  </td>
                </tr>
                <tr>
                  <th scope="row">장소</th>
                  <td v-for="{ marathon } in reviewCards" :key="marathon.marathonId">
                    {{ marathon.location || '정보 없음' }}
                  </td>
                </tr>
                <tr v-for="course in comparisonCourses" :key="course">
                  <th scope="row">{{ course }}</th>
                  <td v-for="card in reviewCards" :key="card.marathon.marathonId">
                    {{ comparisonPrice(card, course) }}
                  </td>
                </tr>
                <tr class="rg-compare-count">
                  <th scope="row">러너 후기</th>
                  <td v-for="{ marathon, reviews, message, reviewSource } in reviewCards" :key="marathon.marathonId">
                    <span v-if="reviewSource">{{ reviewSource.year }}년 </span>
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
                  <td v-for="{ marathon, reviewSource } in reviewCards" :key="marathon.marathonId">
                    <RouterLink class="rg-detail-link" :to="`/marathons/${reviewSource?.marathonId ?? marathon.marathonId}/reviews`">
                      {{ reviewSource ? reviewSource.year + '년 후기' : '전체 리뷰' }} →
                    </RouterLink>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
          <p class="rg-meta">
            주제별 평가는 대회 전체 후기 요약에서 관련 키워드를 찾아 분류했어요. 정보 부족은 평가 근거가 없다는 뜻이에요.
          </p>
        </div>

        <div v-else-if="showingPicks" class="rg-result-state">
          <div v-if="!reviewPicks.length" class="rg-empty">
            <strong>분석된 후기에서 조건에 맞는 근거를 찾지 못했어요.</strong>
            <p>지역이나 코스 범위를 넓히거나 다른 관심사를 물어보세요.</p>
          </div>
          <article
            v-for="(pick, index) in reviewPicks"
            :key="pick.marathonId"
            class="rg-guide-card rg-featured rg-review"
          >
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
          <article
            v-for="{ marathon, reviews, message } in reviewCards"
            :key="marathon.marathonId"
            class="rg-guide-card rg-featured rg-review"
          >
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
              <p v-if="reviews.reviewCount <= 2" class="rg-meta">
                후기 {{ reviews.reviewCount }}건을 바탕으로 한 소수의 의견이에요.
              </p>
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
              <div v-if="item.match" class="rg-match">
                <strong>{{ statusDisplay(item.status).label }}</strong>
                <p v-if="item.match.reasons?.length">{{ item.match.reasons.join(' · ') }}</p>
                <template v-if="item.match.rating">
                  <RouterLink :to="`/marathons/${item.match.rating.sourceId}/reviews`">
                    {{ item.match.rating.year }}년 {{ courseNames[item.match.rating.courseType] || '대회 전체' }}
                    평가 {{ item.match.rating.ratingCount }}건 ↗
                  </RouterLink>
                  <div class="rg-scores">
                    <span v-for="field in ratingFields" :key="field.key">
                      {{ field.label.replace(' 만족도', '') }} <b>{{ Number(item.match.rating[field.key]).toFixed(1) }}</b>
                    </span>
                    <small>5점 만점</small>
                  </div>
                </template>
                <p v-else>지난 회차 평점이 없어 대회 정보만 반영했어요.</p>
              </div>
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

          <div class="note rg-guide-note">
            <p>다른 러너들이 남긴 대회 후기를 둘러볼 수도 있어요.</p>
            <RouterLink class="rg-community-link" to="/community">
              여행기에서 러너 후기 보기 →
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
          <div class="guide-empty rg-empty">
            <span class="kicker">Guide Selection</span>
            <p>질문에 따라 추천 대회, 후기 요약, 비교표가 여기에 표시돼요.</p>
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
      </section>
    </div>
  </div>
</template>

<style scoped>
.rg-personal, .rg-match {
  margin: 14px 0;
  padding: 12px 0;
  border-block: 1px solid var(--line);
  font-size: 14px;
}
.rg-personal p, .rg-match p { margin: 0 0 8px; }
.rg-personal .btn { margin-right: 16px; }
.rg-personal a, .rg-match a { color: var(--red); font-weight: 700; }
.rg-match strong { display: block; margin-bottom: 4px; color: var(--pine); }
.rg-scores { display: flex; align-items: baseline; flex-wrap: wrap; gap: 4px 12px; margin-top: 6px; }
.rg-scores b { color: var(--pine); }

.rg-history, .rg-login {
  margin-left:auto;
  color:var(--red);
  font-size:12px;
}
.rg-history { position:relative; }
.rg-history summary { cursor:pointer; list-style:none; font-weight:800; }
.rg-library {
  position:absolute; z-index:10; right:0; top:calc(100% + 10px);
  width:min(330px, 82vw); max-height:45vh; overflow:auto;
  padding:14px; background:#fcf5e4; border:1px solid var(--line);
  box-shadow:0 6px 18px #40200c22;
}
.rg-library strong { display:block; margin:8px 0 4px; }
.rg-entry { display:flex; gap:8px; border-bottom:1px solid var(--line); }
.rg-entry button { background:none; border:none; padding:9px 0; cursor:pointer; color:inherit; font:inherit; }
.rg-entry button:first-child {
  flex:1; text-align:left; overflow:hidden; white-space:nowrap; text-overflow:ellipsis; color:#23463c;
}
.rg-entry button:hover { text-decoration:underline; }

.rg-bookmarks {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 12px 0;
  border-bottom: 1px solid var(--line);
  flex-wrap: wrap;
}

.rg-bookmarks-label {
  font-size: 12px;
  font-weight: 800;
  color: var(--red);
  letter-spacing: 0.04em;
}

.rg-bookmark-list {
  display: flex;
  align-items: center;
  gap: 6px;
  flex-wrap: wrap;
  flex: 1;
}

.rg-bookmark-tab {
  display: inline-flex;
  align-items: center;
  border: 1px solid #ab9876;
  background: var(--paper-bright);
  font-size: 12px;
}

.rg-bookmark-tab.is-active {
  background: var(--pine);
  border-color: var(--pine);
  color: #fff;
}

.rg-bookmark-btn {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 5px 8px;
  font-weight: 700;
}

.rg-bookmark-title {
  max-width: min(14ch, 45vw);
  overflow: hidden;
  white-space: nowrap;
  text-overflow: ellipsis;
}

.rg-bookmark-tab.is-active .rg-bookmark-btn:hover,
.rg-bookmark-tab.is-active .rg-bookmark-close:hover {
  color: #f4d39a;
}

.rg-ribbon {
  width: 6px;
  height: 10px;
  background: var(--red);
  display: inline-block;
}

.rg-bookmark-tab.is-active .rg-ribbon {
  background: #e5ba77;
}

.rg-bookmark-count {
  font-size: 11px;
  opacity: 0.85;
}

.rg-bookmark-close {
  padding: 5px 7px 5px 2px;
  font-size: 14px;
  line-height: 1;
  opacity: 0.7;
}

.rg-bookmark-new {
  padding: 5px 10px;
  border: 1px dashed #ab9876;
  font-size: 12px;
  font-weight: 700;
  color: var(--muted);
}

.rg-bookmark-new.is-active,
.rg-bookmark-new:hover {
  border-color: var(--red);
  color: var(--red);
}

.rg-chat {
  display: flex;
  flex-direction: column;
}

.rg-chat-head {
  width: 100%;
}

.rg-panel-title {
  flex: 1;
  min-width: 0;
}

.rg-reset-btn {
  font-size: 12px;
  font-weight: 700;
  color: var(--red);
  border-bottom: 1px solid var(--red);
  white-space: nowrap;
}

.rg-chat-body {
  flex: 1;
  max-height: 460px;
  overflow-y: auto;
  padding: 8px 2px;
}

.rg-question p {
  margin: 0;
  white-space: pre-wrap;
  color: #fff;
}

.rg-markdown {
  line-height: 1.65;
  word-break: keep-all;
  overflow-wrap: break-word;
}

.rg-markdown :deep(> :first-child) {
  margin-top: 0;
}

.rg-markdown :deep(> :last-child) {
  margin-bottom: 0;
}

.rg-markdown :deep(p) {
  margin: 0 0 8px;
  white-space: normal;
}

.rg-markdown :deep(strong) {
  font-weight: 800;
  color: var(--red-deep);
  background: rgba(146, 46, 36, 0.08);
  padding: 0 3px;
  border-radius: 3px;
}

.rg-markdown :deep(ul),
.rg-markdown :deep(ol) {
  margin: 6px 0 8px;
  padding-left: 18px;
}

.rg-markdown :deep(li) {
  margin: 3px 0;
}

.rg-markdown :deep(h1),
.rg-markdown :deep(h2),
.rg-markdown :deep(h3),
.rg-markdown :deep(h4) {
  margin: 10px 0 4px;
  font-size: 1em;
  font-weight: 700;
  line-height: 1.4;
}

.rg-markdown :deep(code) {
  padding: 1px 5px;
  border-radius: 4px;
  background: rgba(24, 21, 18, 0.08);
  font-size: 0.92em;
}

.rg-markdown :deep(blockquote) {
  margin: 6px 0;
  padding-left: 10px;
  border-left: 3px solid var(--red);
  opacity: 0.9;
}

.rg-markdown :deep(a) {
  color: var(--red);
  text-decoration: underline;
}

.rg-loading {
  display: flex;
  align-items: center;
  gap: 10px;
}

.rg-dots {
  display: inline-flex;
  gap: 4px;
}

.rg-dots i {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: var(--red);
  animation: rg-pulse 1.1s infinite ease-in-out;
}

.rg-dots i:nth-child(2) { animation-delay: 0.18s; }
.rg-dots i:nth-child(3) { animation-delay: 0.36s; }

@keyframes rg-pulse {
  0%, 80%, 100% { opacity: 0.25; transform: scale(0.8); }
  40% { opacity: 1; transform: scale(1); }
}

.rg-error {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  padding: 12px 14px;
  margin-bottom: 12px;
  border: 1px solid var(--red);
  background: #f8e5e0;
  color: var(--red);
  font-size: 13px;
}

.rg-error p {
  color: var(--red);
}

.rg-retry-btn {
  font-weight: 700;
  color: var(--red);
  border: 1px solid var(--red);
  padding: 4px 10px;
  white-space: nowrap;
}

.rg-retry-btn:hover {
  background: var(--red);
  color: #fff;
}

.rg-composer {
  margin-top: 14px;
  padding-top: 14px;
  border-top: 1px solid var(--line);
}

.rg-input-box {
  display: flex;
  align-items: stretch;
  gap: 8px;
}

.rg-input-box textarea {
  flex: 1;
  min-height: 64px;
  max-height: 140px;
  padding: 10px 12px;
  resize: vertical;
}

.rg-input-box button {
  white-space: nowrap;
  align-self: stretch;
}

.rg-composer-meta {
  display: flex;
  justify-content: space-between;
  gap: 10px;
  margin-top: 6px;
  font-size: 12px;
}

.rg-counter.is-limit {
  color: var(--red);
  font-weight: 700;
}

.rg-results-head {
  justify-content: space-between;
}

.rg-status-pill {
  padding: 4px 10px;
  border: 1px solid #ab9876;
  font-size: 12px;
  font-weight: 700;
  color: var(--muted);
  white-space: nowrap;
}

.rg-status-pill.is-active {
  background: var(--pine);
  border-color: var(--pine);
  color: #fff;
}

.rg-result-state {
  margin-top: 18px;
  display: flex;
  flex-direction: column;
  gap: 14px;
}

.rg-card-list {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.rg-guide-card {
  max-width: none;
  margin: 0;
  padding: 16px 18px;
  background: var(--paper-bright);
  border: 1px solid var(--line);
}

.rg-guide-card.rg-featured {
  border-left: 3px solid var(--red);
}

.rg-guide-card h3 {
  margin: 6px 0 4px;
  font-size: 18px;
}

.rg-guide-card p {
  font-size: 14px;
  line-height: 1.65;
  margin: 6px 0;
}

.rg-guide-card ul {
  margin: 4px 0 10px;
  padding-left: 18px;
  font-size: 13px;
  color: var(--ink);
}

.rg-card-top {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 8px;
  font-size: 12px;
}

.rg-tag {
  color: var(--red);
  font-weight: 800;
}

.rg-price {
  font-weight: 700;
  color: var(--pine);
}

.rg-card-title-link:hover {
  color: var(--red);
  text-decoration: underline;
}

.rg-meta {
  font-size: 13px;
  color: var(--muted);
}

.rg-card-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 14px;
  margin-top: 10px;
  padding-top: 10px;
  border-top: 1px solid var(--line);
}

.rg-detail-link,
.rg-community-link {
  font-size: 13px;
  font-weight: 700;
  color: var(--red);
}

.rg-empty {
  padding: 28px 16px;
  text-align: center;
  color: var(--muted);
}

.rg-empty strong {
  display: block;
  color: var(--ink);
  margin-bottom: 6px;
}

.rg-empty-error strong {
  color: var(--red);
}

.rg-criteria-box {
  background: var(--paper-soft);
  border-left: 3px solid var(--pine);
  padding: 16px 18px;
}

.rg-criteria-title {
  font-weight: 800;
  font-size: 13px;
  color: var(--pine);
  margin-bottom: 10px;
}

.rg-criteria-list {
  margin: 0;
  display: grid;
  gap: 8px;
}

.rg-criteria-list > div {
  display: grid;
  grid-template-columns: 44px 1fr;
  gap: 8px;
  font-size: 13px;
}

.rg-criteria-list dt {
  font-weight: 800;
  color: var(--red);
}

.rg-criteria-list dd {
  margin: 0;
  color: var(--ink);
}

.rg-compare {
  overflow-x: auto;
  border: 1px solid var(--line);
  background: var(--paper-bright);
}

.rg-compare table {
  width: 100%;
  border-collapse: collapse;
  font-size: 13px;
}

.rg-compare th,
.rg-compare td {
  padding: 10px 12px;
  border-bottom: 1px solid var(--line);
  text-align: left;
  vertical-align: top;
}

.rg-compare thead th {
  background: var(--paper-soft);
  font-family: var(--serif);
  font-weight: 700;
}

.rg-compare tbody th {
  width: 82px;
  color: var(--muted);
  font-weight: 700;
  white-space: nowrap;
}

.rg-compare td ul {
  margin: 0;
  padding-left: 16px;
}

.rg-compare [data-rating='긍정'] {
  color: var(--pine);
  font-weight: 700;
}

.rg-compare [data-rating='부정'] {
  color: var(--red);
  font-weight: 700;
}

.rg-compare [data-rating='의견 혼재'] {
  color: #8b5a19;
  font-weight: 700;
}

@media (max-width: 790px) {
  .rg-input-box {
    flex-direction: column;
  }

  .rg-composer-meta {
    flex-direction: column;
    gap: 4px;
  }
}
</style>
