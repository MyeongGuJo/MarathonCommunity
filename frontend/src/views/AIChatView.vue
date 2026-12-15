<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref } from 'vue'
import { RouterLink } from 'vue-router'
import { marathonChatRequest } from '../services/api'

const MAX_LENGTH = 500
const PAGE_TITLE = '런슐랭 가이드 추천'

const exampleQuestions = [
  '부산에서 하는 마라톤',
  '참가비 무료 대회',
  '5만 원 이하 하프',
]

const guideCriteria = [
  { label: '지역', text: '부산, 서울, 제주 등 원하는 개최 지역' },
  { label: '개최일', text: '특정 월이나 기간 등 원하는 일정' },
  { label: '코스', text: '풀, 하프, 10km, 5km 등 참가 종목' },
  { label: '참가비', text: '참가비 무료, 5만 원 이하 등 예산 범위' },
]

const previousTitle = document.title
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

const trimmedQuestion = computed(() => question.value.trim())
const charCount = computed(() => question.value.length)
const isOverLimit = computed(() => charCount.value > MAX_LENGTH)
const isSendDisabled = computed(
  () => pending.value || trimmedQuestion.value.length === 0 || isOverLimit.value
)
const hasConversation = computed(() => messages.value.length > 0)

const resultBadgeText = computed(() => {
  if (pending.value) return '검색 중'
  if (errorMessage.value && !lastExchange.value) return '재시도 필요'
  if (lastExchange.value) return '답변 완료'
  return '첫 방문'
})

const resultSubtitle = computed(() => {
  if (pending.value) return '조건에 맞는 마라톤 후보를 조회하고 있어요'
  if (lastExchange.value) return '가장 최근 질문에 대한 가이드 답변'
  return '지역 · 개최일 · 코스 · 참가비 기준 안내'
})

onMounted(() => {
  document.title = PAGE_TITLE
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
    const data = await marathonChatRequest(trimmed)
    const answer = data.answer.trim()
    messages.value.push({
      id: nextMessageId++,
      role: 'assistant',
      text: answer,
    })
    lastExchange.value = {
      question: trimmed,
      answer,
    }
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

function resetConversation() {
  if (pending.value) return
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
          <strong class="rg-current" aria-current="page">AI 대회 추천</strong>
        </nav>
      </div>
    </header>

    <main class="rg-book" aria-label="런슐랭 가이드 추천">
      <section class="rg-hero" aria-labelledby="hero-title">
        <div class="rg-hero-copy">
          <p class="rg-eyebrow">Race Guide</p>
          <h1 id="hero-title">런슐랭 가이드 추천</h1>
          <p class="rg-hero-desc">
            지역, 개최일, 코스, 참가비 중 원하는 조건 하나부터 말해보세요.
          </p>
        </div>
        <div class="rg-seal" aria-hidden="true">
          Guide<br />Selection
        </div>
      </section>

      <div class="rg-grid">
        <section class="rg-panel rg-chat" aria-labelledby="chat-title">
          <div class="rg-panel-head">
            <span class="rg-mark" aria-hidden="true">R</span>
            <div class="rg-panel-title">
              <h2 id="chat-title">가이드에게 물어보기</h2>
              <small>지역 · 개최일 · 코스 · 참가비</small>
            </div>
            <button
              v-if="hasConversation"
              type="button"
              class="rg-reset-btn"
              :disabled="pending"
              @click="resetConversation"
            >
              새 질문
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
              어떤 대회를 찾고 계세요? 원하는 조건을 편하게 적어주세요.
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
              <span>조건에 맞는 대회를 찾고 있어요…</span>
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
            <label class="sr-only" for="guide-question">추천 질문</label>
            <div class="rg-input-box" :class="{ 'is-disabled': pending }">
              <textarea
                id="guide-question"
                ref="inputRef"
                v-model="question"
                rows="2"
                :maxlength="MAX_LENGTH"
                :disabled="pending"
                placeholder="예: 부산에서 5만 원 이하 하프 대회"
                @keydown="handleKeydown"
              ></textarea>
              <button type="submit" :disabled="isSendDisabled">
                {{ pending ? '추천 중…' : '보내기' }}
              </button>
            </div>
            <div class="rg-composer-meta">
              <small class="rg-hint">
                예시 질문을 눌러 입력해 볼 수 있어요. 각 질문은 개별적으로 추천됩니다.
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
              <h2 id="results-title">추천 안내</h2>
              <small>{{ resultSubtitle }}</small>
            </div>
            <span class="rg-status-pill" :class="{ 'is-active': !!lastExchange }">
              {{ resultBadgeText }}
            </span>
          </header>

          <div v-if="pending" class="rg-result-state">
            <article class="rg-guide-card rg-featured">
              <span class="rg-tag">조회 중</span>
              <h3>“{{ activeQuestion }}”</h3>
              <p class="rg-guide-text">
                등록된 마라톤 대회의 지역, 일정, 코스, 참가비 정보를 확인하고 있어요.
              </p>
            </article>
          </div>

          <div v-else-if="lastExchange" class="rg-result-state">
            <article class="rg-guide-card rg-featured">
              <span class="rg-tag">최근 가이드 답변</span>
              <h3>{{ lastExchange.question }}</h3>
              <p class="rg-answer-copy">{{ lastExchange.answer }}</p>
            </article>

            <div class="rg-guide-note">
              <p>
                현재 추천 API는 텍스트 답변으로 안내하고 있어요. 조건을 바꿔 다시 질문하거나
                커뮤니티에서 러너들의 대회 후기를 함께 살펴볼 수 있어요.
              </p>
              <RouterLink class="rg-community-link" to="/community">
                커뮤니티에서 러너 후기 보기 →
              </RouterLink>
            </div>
          </div>

          <div v-else-if="errorMessage" class="rg-result-state">
            <div class="rg-empty rg-empty-error">
              <strong>추천을 불러오지 못했어요</strong>
              <p>입력한 질문은 그대로 남아 있어요. 잠시 후 다시 시도해 주세요.</p>
            </div>
          </div>

          <div v-else class="rg-result-state">
            <div class="rg-empty">
              대회를 검색하면<br />
              여기에 최근 가이드 답변이 정리돼요.
            </div>

            <div class="rg-criteria-box">
              <p class="rg-criteria-title">이런 조건으로 물어볼 수 있어요</p>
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
        <span>런슐랭 가이드 추천</span>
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

.rg-guide-card {
  padding: 15px 16px;
  border-bottom: 1px solid var(--rg-line);
}

.rg-featured {
  border-left: 2px solid var(--rg-red);
  background: #f2eeeb;
}

.rg-tag {
  display: inline-block;
  font-size: 11px;
  font-weight: 800;
  color: var(--rg-red-deep);
}

.rg-guide-card h3 {
  margin: 6px 0 8px;
  font-size: 15px;
  font-weight: 800;
  letter-spacing: -0.03em;
  color: var(--rg-ink);
  word-break: keep-all;
}

.rg-guide-text,
.rg-answer-copy {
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
