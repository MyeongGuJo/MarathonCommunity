<script setup>
import { computed, ref } from 'vue'

const props = defineProps({ initial: { type: String, default: '' }, label: String, busy: Boolean })
defineEmits(['save', 'cancel'])
const draft = ref(props.initial)
const length = computed(() => Array.from(draft.value.trim()).length)
</script>

<template>
  <form @submit.prevent="length && length <= 2000 && !busy && $emit('save', draft.trim())">
    <textarea :value="draft" @input="draft = $event.target.value"
      :aria-label="label" :placeholder="label + ' 내용을 입력하세요'"
      rows="3" :disabled="busy" required />
    <div>
      <small :class="{ over: length > 2000 }">{{ length }} / 2,000</small>
      <button v-if="initial" type="button" class="btn" :disabled="busy" @click="$emit('cancel')">취소</button>
      <button class="btn" :disabled="busy || !length || length > 2000">{{ busy ? '처리 중…' : label }}</button>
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
