<script setup>
import { computed } from 'vue'
import { useRoute } from 'vue-router'
import { authState } from '../services/api'
import { useCalendar } from '../services/calendar'

const props = defineProps({ id: { type: Number, required: true } })
const route = useRoute()
const { ids, pending, ready, error, update } = useCalendar()
const saved = computed(() => ids.value.includes(props.id))
</script>

<template>
  <div class="save-race">
    <RouterLink v-if="!authState.member" class="btn" :to="{ path: '/account', query: { redirect: route.fullPath } }">
      로그인하고 내 달력에 저장
    </RouterLink>
    <template v-else>
      <button v-if="error" class="btn" @click="update()">다시 조회</button>
      <button v-else class="btn" :class="{ primary: !saved }" :disabled="!ready || pending"
        :aria-pressed="saved" @click="update(id)">
        {{ pending ? '처리 중…' : saved ? '✓ 저장 해제' : '＋ 내 달력에 저장' }}
      </button>
      <RouterLink v-if="saved" :to="{ path: '/passport/calendar', query: { race: id } }">내 달력 보기 ↗</RouterLink>
      <span v-if="error" role="alert">{{ error }}</span>
    </template>
  </div>
</template>

<style scoped>
.save-race { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; margin: 16px 0; }
</style>
