<script setup>
import { computed, onMounted, ref } from 'vue'

const props = defineProps({ initial: { type: String, default: '' }, label: String, busy: Boolean, reply: Boolean })
defineEmits(['save', 'cancel'])
const input = ref(null)
onMounted(() => {
  if (props.reply || props.initial) input.value.focus()
})
const maxLength = 500
const draft = ref(props.initial)
const length = computed(() => Array.from(draft.value.trim()).length)

function onInput({ target }) {
  // 서버와 같이 유니코드 코드 포인트로 세고, 커서 뒤의 기존 내용은 유지한다.
  const value = target.value
  const excess = Array.from(value.trim()).length - maxLength
  if (excess > 0) {
    const end = Math.min(target.selectionStart, value.trimEnd().length)
    const before = Array.from(value.slice(0, end))
    const start = before.slice(0, Math.max(0, before.length - excess)).join('').length
    if (before.length < excess) {
      target.value = draft.value
    } else {
      target.value = value.slice(0, start) + value.slice(end)
      target.setSelectionRange(start, start)
    }
  }
  draft.value = target.value
}
</script>

<template>
  <form class="note-form" @submit.prevent="length && length <= maxLength && !busy && $emit('save', draft.trim())">
    <div class="writing">
      <svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true">
        <path fill="currentColor" d="M3 17 16 4l4 4L7 21l-5 1zm14-14 1-1a2 2 0 0 1 3 0l1 1a2 2 0 0 1 0 3l-1 1z"/>
      </svg>
      <textarea ref="input" :value="draft" @input="onInput" :aria-label="label"
        :placeholder="reply ? '답글을 남겨 보세요.' : '이 여행기에 한 줄 남겨 보세요.'"
        rows="1" :class="{ expanded: reply || initial || draft }" :disabled="busy" required />
    </div>
    <div class="controls">
      <small>{{ length }} / {{ maxLength }}</small>
      <button v-if="initial || reply" type="button" :disabled="busy" @click="$emit('cancel')">취소</button>
      <button class="submit" :disabled="busy || !length || length > maxLength">{{ busy ? '처리 중…' : label }}</button>
    </div>
  </form>
</template>

<style scoped>
.note-form {
  margin: 12px 0;
  border: 1px solid #ab9876;
  background: var(--paper-bright);
  padding: 12px 16px 10px;
}
.note-form:focus-within { border-color: var(--red); }
.writing { display: flex; gap: 10px; border-bottom: 1px dashed var(--line); padding-bottom: 8px; }
svg { flex: none; margin-top: 5px; color: var(--pine); }
.note-form textarea {
  display: block;
  min-height: 28px;
  max-height: 14rem;
  padding: 0;
  border: none;
  background: transparent;
  resize: none;
  font: 16px/1.7 var(--sans);
}
.note-form textarea::placeholder { font-family: var(--serif); color: var(--muted); }
.note-form textarea:focus { outline: none; }
/* 취소 버튼을 누르는 동안 포커스가 이동해도 입력창 높이를 유지한다. */
.note-form textarea:is(:focus, .expanded) { min-height: 3.4em; field-sizing: content; }
.controls { display: flex; align-items: center; gap: 14px; margin-top: 8px; font-size: 14px; }
.controls small { margin-right: auto; font: 14px Georgia, serif; }
.submit { padding: 8px 17px; background: var(--ink); color: var(--paper-bright); font-weight: 700; }
.submit:disabled { opacity: .72; }
.submit:enabled:hover { background: var(--red); }
@media (max-width: 540px) {
  .note-form { padding: 10px; }
  .controls { gap: 8px; }
  .submit { padding: 8px 10px; }
}
</style>
