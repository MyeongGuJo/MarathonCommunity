<script setup>
import { computed, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import { authState, marathonOptionsRequest } from '../services/api'
import { useCalendar } from '../services/calendar'
import RaceCalendar from '../components/RaceCalendar.vue'
import PassportStamps from '../components/PassportStamps.vue'
import PassportPreferences from '../components/PassportPreferences.vue'

const route = useRoute()
const tabs = [
  ['/passport', '완주 도장'],
  ['/passport/manage', '도장 관리'],
  ['/passport/calendar', '캘박'],
  ['/passport/preferences', '러닝 취향'],
]
const page = computed(() => tabs.findIndex(([path]) => route.path.replace(/\/$/, '') === path))
const needsRaces = computed(() => ['manage', 'calendar'].includes(route.params.tab))
const { ids, ready, pending, error, update } = useCalendar(needsRaces)
const races = ref([])
const loaded = ref(false)
const failure = ref('')
async function load() {
  failure.value = ''
  try {
    races.value = await marathonOptionsRequest()
    loaded.value = true
  } catch (e) {
    failure.value = e.message
  }
}
watch(needsRaces, needed => {
  if (needed && !loaded.value) load()
}, { immediate: true })
</script>

<template>
  <div v-if="authState.member" class="book">
    <div class="row mast">
      <h1>러닝 여권</h1>
      <RouterLink to="/">＋ 대회 찾기</RouterLink>
    </div>
    <nav aria-label="여권 목차">
      <RouterLink v-for="[path, label] in tabs" :key="path" :to="path">{{ label }}</RouterLink>
    </nav>
    <PassportPreferences v-if="route.params.tab === 'preferences'" />
    <div v-else-if="needsRaces && (error || failure)" class="notice" role="alert">
      {{ error || failure }}
      <button class="btn" @click="error ? update() : load()">다시 시도</button>
    </div>
    <div v-else-if="needsRaces && (!ready || !loaded)" class="notice" role="status">여권을 펼치고 있어요…</div>
    <RaceCalendar v-else-if="route.params.tab === 'calendar'" :races="races.filter(r => ids.includes(r.marathonId))"
      :pending="pending" @remove="update" />
    <PassportStamps v-else :races="races" :ids="ids" />
    <div class="row turns">
      <RouterLink v-if="page > 0" :to="tabs[page-1][0]">← {{ tabs[page-1][1] }}</RouterLink><span v-else />
      <span>{{ page * 2 + 1 }} – {{ page * 2 + 2 }} / {{ tabs.length * 2 }}</span>
      <RouterLink v-if="page + 1 < tabs.length" :to="tabs[page+1][0]">{{ tabs[page+1][1] }} →</RouterLink><span v-else />
    </div>
  </div>
</template>

<style scoped>
.book { color: var(--ink); }
.mast { margin-bottom: 18px; }
.mast h1 { margin: 0; font-size: 30px; }
.mast a, .turns a { font-weight: bold; color: var(--red); }
nav { display: flex; background: var(--red-deep); border-radius: 10px 10px 0 0; gap: 4px; padding: 8px 8px 0; }
nav a { text-align: center; font-weight: bold; padding: 12px 3%; background: #deceaf; border-radius: 6px 6px 0 0; }
nav a[aria-current] { color: var(--red); background: var(--paper); box-shadow: inset 0 3px #be9456; }
.notice { padding: 50px 4%; }
.turns { border-top: 1px solid var(--line); padding: 16px 3% 0; font-size: 14px; }
.book :deep(.leaves) { display: grid; grid-template-columns: repeat(2,minmax(0,1fr)); }
.book :deep(.leaf) { min-width: 0; padding: 28px 6%; background: linear-gradient(270deg,#5834181c,transparent 5%); }
.book :deep(.leaf + .leaf) { border-left: 1px dashed var(--line); background: linear-gradient(90deg,#5834181c,transparent 5%); }
.book :deep(.folio) { font: bold 13px Georgia,serif; letter-spacing: .12em; border-bottom: 1px solid; padding-bottom: 14px; }
.book :deep(.entry) { padding: 18px 0; border-bottom: 1px dashed var(--line); overflow-wrap: anywhere; }
.book :deep(.entry small) { color: var(--muted); display: block; margin-top: 5px; }
@media(max-width: 800px) {
  .book :deep(.leaves) { display: block; }
  .book :deep(.leaves .leaf) { background: none; border: none; padding: 20px 1%; }
  nav a { flex: auto; font-size: 13px; padding: 12px 1px; }
}
</style>
