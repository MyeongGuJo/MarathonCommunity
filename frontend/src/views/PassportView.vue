<script setup>
import { computed, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import { authState, marathonOptionsRequest } from '../services/api'
import { useCalendar } from '../services/calendar'
import RaceCalendar from '../components/RaceCalendar.vue'
import PassportStamps from '../components/PassportStamps.vue'
import PassportPreferences from '../components/PassportPreferences.vue'
import StampBook from '../components/StampBook.vue'
import { fetchMemberVerifications } from '../services/verificationApi'

const route = useRoute()
const publicOwner = computed(() => route.params.memberId)
const profile = ref(null)
const profileError = ref('')
let request = 0
async function loadProfile() {
  const id = ++request
  profile.value = null
  profileError.value = ''
  if (!publicOwner.value) return
  try {
    const result = await fetchMemberVerifications(publicOwner.value)
    if (request === id) profile.value = result
  } catch (e) {
    if (request === id) profileError.value = e.message
  }
}
watch(publicOwner, loadProfile, { immediate: true })
const tabs = [
  ['/passport', '완주 도장'],
  ['/passport/manage', '도장 관리'],
  ['/passport/calendar', '내 달력'],
  ['/passport/preferences', '러닝 취향'],
]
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
  <div v-if="publicOwner" class="book">
    <div class="row mast">
      <h1>{{ profile ? profile.memberName + '님의 완주 도장' : '완주 도장' }}</h1>
      <RouterLink to="/passport">내 러너 여권 ↗</RouterLink>
    </div>
    <p v-if="profileError" role="alert">{{ profileError }} <button class="btn" @click="loadProfile">다시 시도</button></p>
    <p v-else-if="!profile" role="status">완주 도장을 불러오고 있어요.</p>
    <StampBook v-else :key="profile.memberId" :records="profile.verifications" />
  </div>
  <div v-else-if="authState.member" class="book">
    <h1 class="sr-only">러너 여권</h1>
    <nav aria-label="여권 목차">
      <RouterLink v-for="[path, label] in tabs" :key="path" :to="path">{{ label }}</RouterLink>
    </nav>
    <div :class="{ 'atlas-book': route.params.tab }">
    <PassportPreferences v-if="route.params.tab === 'preferences'" />
    <div v-else-if="needsRaces && (error || failure)" class="notice" role="alert">
      {{ error || failure }}
      <button class="btn" @click="error ? update() : load()">다시 시도</button>
    </div>
    <div v-else-if="needsRaces && (!ready || !loaded)" class="notice" role="status">여권을 펼치고 있어요…</div>
    <RaceCalendar v-else-if="route.params.tab === 'calendar'" :races="races.filter(r => ids.includes(r.marathonId))"
      :pending="pending" @remove="update" />
    <PassportStamps v-else :races="races" :ids="ids" />
    </div>
  </div>
</template>

<style scoped>
.book { color: var(--ink); }
.mast { margin-bottom: 18px; }
.mast h1 { margin: 0; font-size: 30px; }
.mast a { font-weight: bold; color: var(--red); }
nav { display: flex; background: var(--red-deep); border-radius: 10px 10px 0 0; gap: 4px; padding: 8px 8px 0; }
nav a { text-align: center; font-weight: bold; padding: 12px 3%; background: #deceaf; border-radius: 6px 6px 0 0; }
nav a[aria-current] { color: var(--red); background: var(--paper); box-shadow: inset 0 3px #be9456; }
.notice { padding: 50px 4%; }
.book > nav + .atlas-book,
.book > nav + div :deep(.atlas-book) {
  border-top: 0;
  border-radius: 0 0 6px 6px;
}
.book > .atlas-book { height: calc(var(--page-height) + 5px); overflow: auto; }
.book > .atlas-book :deep(.leaves) { min-height: var(--page-height); }
@media(min-width:801px) {
  .book > .atlas-book :deep(.leaves) { height: var(--page-height); }
  .book > .atlas-book :deep(.leaf) { overflow-y: auto; }
}
.book :deep(.leaves) { display: grid; grid-template-columns: repeat(2,minmax(0,1fr)); }
.book :deep(.leaf) { min-width: 0; padding: 28px 6%; background: linear-gradient(270deg,#5834181c,transparent 5%); outline: 1px solid #9a844950; outline-offset: -15px; }
.book :deep(.leaf + .leaf) { border-left: 1px solid #a7997d; background: linear-gradient(90deg,#5834181c,transparent 5%); }
.book :deep(.folio) { font: bold 13px Georgia,serif; letter-spacing: .12em; border-bottom: 3px double #ad986e; padding-bottom: 14px; }
.book :deep(.entry) { padding: 18px 0; border-bottom: 1px dashed var(--line); overflow-wrap: anywhere; }
.book :deep(.entry small) { color: var(--muted); display: block; margin-top: 5px; }
@media(max-width: 800px) {
  .book :deep(.leaves) { display: block; }
  .book :deep(.leaves .leaf) { background: none; border: none; padding: 20px 5%; outline-offset: -7px; }
  .book :deep(.leaves .leaf + .leaf) { border-top: 1px solid #a7997d; }
  nav a { flex: auto; font-size: 13px; padding: 12px 1px; }
}
</style>
