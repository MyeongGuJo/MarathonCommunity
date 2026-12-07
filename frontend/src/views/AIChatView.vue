<template>
  <section class="chat">
    <header class="chat-heading">
      <h1>AI 여행 채팅</h1>
      <button
        v-if="hasStarted"
        type="button"
        id="reset"
        :disabled="pending"
        @click="resetChat"
      >
        새 대화
      </button>
    </header>

    <div class="chat-panel">
      <div v-if="!hasStarted" id="welcome" class="welcome">
        <div class="welcome-banner">
          <div class="welcome-copy">
            <h2>어디로 떠나고 싶으세요?</h2>
            <p>서울·부산은 물론 전국 관광지를 찾아보고, 궁금한 곳의 소개와 주소를 확인하세요.</p>
          </div>
          <div class="compass" aria-hidden="true">
            <span class="north">N</span>
            <span class="east">E</span>
            <span class="south">S</span>
            <span class="west">W</span>
            <i class="needle"></i>
          </div>
        </div>

        <div class="examples">
          <h3>이런 질문으로 시작해 보세요</h3>
          <div class="prompt-list">
            <button
              v-for="example in examplePrompts"
              :key="example.question"
              type="button"
              @click="selectExample(example.question)"
            >
              <span class="place">{{ example.place }}</span>
              <span>{{ example.label }}</span>
            </button>
          </div>
        </div>
      </div>

      <div
        v-else
        ref="messagesRef"
        id="messages"
        class="messages"
        role="log"
        aria-label="대화 내용"
        aria-live="polite"
        tabindex="0"
      >
        <div
          v-for="msg in messages"
          :key="msg.id"
          class="message"
          :class="msg.role"
        >
          <strong>{{ msg.role === 'user' ? '나' : 'EnjoyTrip AI' }}</strong>
          <p>{{ msg.text }}</p>
        </div>
      </div>

      <form id="composer" class="composer" @submit.prevent="submitQuestion">
        <label class="sr-only" for="question">여행 질문</label>
        <div class="input-row">
          <textarea
            ref="inputRef"
            id="question"
            v-model="question"
            rows="2"
            maxlength="500"
            placeholder="예: 부산 관광지 한 곳을 소개해 줘"
            @keydown="handleKeydown"
          ></textarea>
          <button
            id="send"
            class="send"
            type="submit"
            :disabled="isSendDisabled"
          >
            보내기
          </button>
        </div>
        <div class="composer-notes">
          <span id="chat-status" role="status">{{ statusText }}</span>
          <span class="key-hint">Enter 전송 · Shift+Enter 줄바꿈</span>
        </div>
      </form>
    </div>
  </section>
</template>

<script setup>
import { computed, nextTick, ref } from 'vue'

const SOURCE_LABEL = '자료 제공 · 한국관광공사'

const examplePrompts = [
  {
    place: '서울',
    label: '관광지 목록 둘러보기',
    question: '서울 관광지 목록을 보여줘.',
  },
  {
    place: '부산',
    label: '관광지 한 곳 소개받기',
    question: '부산 관광지 한 곳을 소개해 줘.',
  },
  {
    place: '서울',
    label: '여행지 소개와 주소 보기',
    question: '서울 관광지 한 곳의 소개와 주소를 알려줘.',
  },
  {
    place: '제주',
    label: '전국 다른 지역 둘러보기',
    question: '제주도 관광지 한 곳을 소개해 줘.',
  },
]

const question = ref('')
const messages = ref([])
const hasStarted = ref(false)
const pending = ref(false)
const statusText = ref(SOURCE_LABEL)

const inputRef = ref(null)
const messagesRef = ref(null)

let nextMessageId = 1

const isSendDisabled = computed(
  () => pending.value || question.value.trim().length === 0
)

async function appendMessage(role, text) {
  messages.value.push({
    id: nextMessageId++,
    role,
    text,
  })
  await nextTick()
  if (messagesRef.value) {
    messagesRef.value.scrollTop = messagesRef.value.scrollHeight
  }
}

function selectExample(promptText) {
  question.value = promptText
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

async function submitQuestion() {
  const trimmed = question.value.trim()
  if (!trimmed || pending.value) return

  hasStarted.value = true
  await appendMessage('user', trimmed)
  pending.value = true
  statusText.value = '답변을 준비하고 있어요…'
  question.value = ''
  inputRef.value?.focus()

  try {
    const response = await fetch('/ai/chat', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ message: trimmed }),
    })
    const data = await response.json().catch(() => ({}))
    if (!response.ok || !data.answer) {
      throw new Error(
        data.message || '답변을 받지 못했어요. 잠시 후 다시 시도해 주세요.'
      )
    }
    await appendMessage('assistant', data.answer)
    statusText.value = SOURCE_LABEL
  } catch (error) {
    statusText.value =
      error instanceof TypeError
        ? '서버에 연결할 수 없어요. 연결을 확인한 뒤 다시 보내 주세요.'
        : error.message
    if (!question.value) {
      question.value = trimmed
    }
  } finally {
    pending.value = false
  }
}

function resetChat() {
  messages.value = []
  hasStarted.value = false
  question.value = ''
  statusText.value = SOURCE_LABEL
  inputRef.value?.focus()
}
</script>

<style scoped>
.chat {
  --blue: #2563eb;
  --ink: #172554;
  --muted: #52647d;
  --line: #dce4ef;
  color: var(--ink);
  width: min(960px, calc(100% - 40px));
  margin: clamp(24px, 5vh, 54px) auto 40px;
}

.chat *,
.chat *::before,
.chat *::after {
  box-sizing: border-box;
}

.chat button,
.chat textarea {
  font: inherit;
}

.chat button {
  cursor: pointer;
}

.chat :focus-visible {
  outline: 3px solid #2563eb;
  outline-offset: 3px;
}

.chat-heading {
  display: flex;
  align-items: center;
  justify-content: space-between;
  min-height: 42px;
  margin-bottom: 15px;
}

.chat-heading h1 {
  font-size: 1.5rem;
  margin: 0;
  letter-spacing: -0.045em;
}

#reset {
  padding: 8px 15px;
  background: white;
  border: 1px solid var(--line);
  border-radius: 7px;
  color: var(--muted);
}

.chat-panel {
  overflow: hidden;
  background: white;
  border: 1px solid var(--line);
  border-radius: 14px;
  box-shadow: 0 6px 22px rgb(23 37 84 / 4%);
}

.welcome-banner {
  isolation: isolate;
  position: relative;
  overflow: hidden;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 20px;
  min-height: 200px;
  padding: 32px clamp(22px, 4vw, 48px);
  background: #eaf1ff;
}

.welcome-banner::before {
  content: "";
  position: absolute;
  inset: 0;
  z-index: -1;
  background: repeating-radial-gradient(
    circle at 87% 58%,
    transparent 0 48px,
    #ccdbf5 49px,
    transparent 50px
  );
  mask-image: linear-gradient(90deg, transparent 24%, black 85%);
}

.welcome-copy h2 {
  font-size: clamp(1.65rem, 3.6vw, 2.65rem);
  line-height: 1.27;
  letter-spacing: -0.06em;
  word-break: keep-all;
  margin: 0 0 10px;
}

.welcome-copy p {
  margin: 0;
  color: #445b7d;
  line-height: 1.7;
  word-break: keep-all;
}

.compass {
  width: 134px;
  aspect-ratio: 1;
  flex: none;
  border: 1px solid #9ab4df;
  border-radius: 50%;
  position: relative;
  background: radial-gradient(circle, #f4f8ff 62%, transparent 63%),
    repeating-conic-gradient(from -0.5deg, #90aad0 0 1deg, #e0ebfc 1deg 10deg);
  box-shadow: 0 0 0 7px #eaf1ff, 0 0 0 8px #c8d8f2;
}

.compass span {
  position: absolute;
  color: #60799d;
  font: 700 0.7rem/1 Arial, sans-serif;
}

.north {
  top: 9%;
  left: 50%;
  transform: translateX(-50%);
}

.east {
  right: 9%;
  top: 50%;
  transform: translateY(-50%);
}

.south {
  bottom: 9%;
  left: 50%;
  transform: translateX(-50%);
}

.west {
  left: 9%;
  top: 50%;
  transform: translateY(-50%);
}

.needle {
  position: absolute;
  inset: 20% 42%;
  transform: rotate(34deg);
  background: linear-gradient(to bottom, #2563eb 50%, #9bb5dd 50%);
  clip-path: polygon(50% 0, 100% 50%, 50% 100%, 0 50%);
}

.compass::after {
  content: "";
  position: absolute;
  width: 6%;
  aspect-ratio: 1;
  left: 47%;
  top: 47%;
  border-radius: 50%;
  background: white;
}

.examples {
  padding: 28px clamp(18px, 4vw, 36px) 32px;
}

.examples h3 {
  margin: 0 0 14px;
  font-size: 1rem;
}

.prompt-list {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 10px;
}

.prompt-list button {
  display: grid;
  align-content: start;
  gap: 8px;
  padding: 16px;
  text-align: left;
  line-height: 1.55;
  word-break: keep-all;
  color: var(--ink);
  background: white;
  border: 1px solid var(--line);
  border-radius: 9px;
}

.prompt-list button:hover,
#reset:hover {
  border-color: #93afe8;
  background: #f5f8ff;
}

.place {
  color: #2754a8;
  font-weight: 700;
  font-size: 0.875rem;
}

.messages {
  height: clamp(240px, 49vh, 510px);
  overflow-y: auto;
  overscroll-behavior: contain;
  padding: 24px clamp(18px, 4vw, 36px);
}

.message {
  max-width: 82%;
  width: fit-content;
  margin-bottom: 18px;
}

.message.user {
  margin-left: auto;
}

.message strong {
  display: block;
  font-size: 0.875rem;
  color: var(--muted);
  margin-bottom: 6px;
}

.message.user strong {
  text-align: right;
}

.message p {
  margin: 0;
  padding: 11px 15px;
  line-height: 1.65;
  white-space: pre-wrap;
  overflow-wrap: anywhere;
  background: #f1f4f8;
  border-radius: 3px 13px 13px;
}

.message.user p {
  background: #eaf1ff;
  border-radius: 13px 3px 13px 13px;
}

.composer {
  padding: 20px clamp(18px, 4vw, 36px);
  border-top: 1px solid var(--line);
}

.input-row {
  display: flex;
  align-items: flex-end;
  gap: 8px;
  padding: 8px;
  border: 1px solid #abbad0;
  border-radius: 10px;
}

.input-row:focus-within {
  border-color: var(--blue);
  box-shadow: 0 0 0 2px #dbe7ff;
}

.input-row textarea {
  min-width: 0;
  flex: 1;
  padding: 5px;
  resize: none;
  border: 0;
  outline: 0;
  color: var(--ink);
  background: transparent;
  line-height: 1.5;
}

.input-row textarea::placeholder {
  color: #63738a;
}

.send {
  background: var(--blue);
  color: white;
  padding: 10px 18px;
  border: 0;
  border-radius: 7px;
  font-weight: 700;
}

.send:hover:enabled {
  background: #1d4ed8;
}

.send:disabled {
  background: #e1e9f6;
  color: #536887;
  cursor: default;
}

.composer-notes {
  display: flex;
  justify-content: space-between;
  gap: 10px;
  margin-top: 9px;
  font-size: 0.8125rem;
  line-height: 1.5;
  color: var(--muted);
}

.sr-only {
  position: absolute;
  width: 1px;
  height: 1px;
  clip-path: inset(50%);
  overflow: hidden;
  white-space: nowrap;
}

@media (max-width: 640px) {
  .chat {
    width: calc(100% - 24px);
    margin: 18px auto 24px;
  }

  .chat-heading {
    padding-inline: 3px;
    margin-bottom: 8px;
  }

  .welcome-banner {
    min-height: 145px;
    padding: 22px 18px;
    gap: 12px;
  }

  .compass {
    width: 64px;
  }

  .compass span {
    font-size: 0.5rem;
  }

  .examples {
    padding: 18px;
  }

  .prompt-list {
    grid-template-columns: 1fr;
    gap: 7px;
  }

  .prompt-list button {
    display: flex;
    align-items: baseline;
    gap: 12px;
    padding: 10px 12px;
  }

  .place {
    flex: none;
  }

  .composer {
    padding: 15px;
  }

  .key-hint {
    display: none;
  }

  .send {
    padding: 10px 12px;
  }
}
</style>
