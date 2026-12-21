<script setup>
import { computed, ref } from 'vue'

const props = defineProps({ initial: { type: String, default: '' }, label: String, busy: Boolean })
defineEmits(['save', 'cancel'])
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
  <form @submit.prevent="length && length <= maxLength && !busy && $emit('save', draft.trim())">
    <textarea :value="draft" @input="onInput"
      :aria-label="label" :placeholder="label + ' 내용을 입력하세요'"
      rows="3" :disabled="busy" required />
    <div>
      <small :class="{ over: length > maxLength }">{{ length }} / {{ maxLength }}</small>
      <button v-if="initial" type="button" class="btn" :disabled="busy" @click="$emit('cancel')">취소</button>
      <button class="btn" :disabled="busy || !length || length > maxLength">{{ busy ? '처리 중…' : label }}</button>
    </div>
  </form>
</template>

<style scoped>
form { margin: 12px 0; }
textarea { display: block; width: 100%; box-sizing: border-box; padding: 12px; font: inherit; resize: vertical; border: 1px solid #8888; border-radius: 6px; }
div { display: flex; justify-content: flex-end; align-items: center; gap: 8px; margin-top: 6px; }
small { margin-right: auto; color: var(--muted); }
.over { color: var(--red); }
</style>
