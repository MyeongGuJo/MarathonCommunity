<script setup>
import { computed, inject } from 'vue'

const props = defineProps({ id: Number, name: String })
const calendar = inject('quickCalendar', null)
const saved = computed(() => calendar?.ids.value.includes(props.id))
const action = computed(() => calendar?.error.value ? '다시 조회' : saved.value ? '저장 해제' : '내 달력에 저장')
</script>

<template>
  <button v-if="calendar && id && (calendar.ready.value || calendar.error.value)"
    type="button" class="quick-save" :disabled="calendar.pending.value"
    :aria-pressed="saved" :aria-label="(name || '대회') + ' ' + action"
    :title="calendar.error.value || action"
    @click="calendar.error.value ? calendar.update() : calendar.update(id)">
    {{ calendar.error.value ? '재시도' : saved ? '✓ 저장됨' : '＋ 저장' }}
  </button>
</template>

<style scoped>
.quick-save { flex: none; align-self: center; font: bold 12px var(--sans); white-space: nowrap; cursor: pointer;
  background: var(--paper-bright); color: var(--red); border: 1px solid var(--line); border-radius: 5px; padding: 8px 6px; }
.quick-save[aria-pressed=true] { color: white; background: var(--red); }
.quick-save:disabled { opacity: .6; }
</style>
