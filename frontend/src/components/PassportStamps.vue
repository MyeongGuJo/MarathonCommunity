<script setup>
import { computed, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import MarathonVerificationBox from './MarathonVerificationBox.vue'
import { fetchMyVerifications, deleteMyMarathonVerification } from '../services/verificationApi'
import { courseNames, reviewWriteRoute } from '../services/reviewRating'
import { authState } from '../services/api'

const props = defineProps({ races: Array, ids: Array })
const route = useRoute()
const router = useRouter()
const records = ref([])
const loading = ref(true)
const error = ref('')
const deleting = ref(false)
const query = ref('')
const selected = ref(null)
const fresh = ref(null)
const page = ref(0)
const managing = computed(() => route.path === '/passport/manage')
const candidates = computed(() => {
  const done = new Set(records.value.map(r => r.marathonId))
  const saved = new Set(props.ids)
  return props.races.filter(r => r.status === 'FINISHED' && !done.has(r.marathonId))
    .sort((a,b) => Number(saved.has(b.marathonId)) - Number(saved.has(a.marathonId))
      || (b.eventDate || '').localeCompare(a.eventDate || ''))
})
const matches = computed(() => candidates.value.filter(r => r.name.includes(query.value.trim())))
const spread = computed(() => records.value.slice(page.value * 8, page.value * 8 + 8))

watch([candidates, () => route.query.race], () => {
  selected.value = candidates.value.find(r => r.marathonId === Number(route.query.race))
}, { immediate: true })

async function load() {
  loading.value = true
  error.value = ''
  try {
    records.value = await fetchMyVerifications()
    page.value = 0
  } catch (e) {
    error.value = e.message
  } finally {
    loading.value = false
  }
}
load()

async function verified(record) {
  fresh.value = record?.marathonId
  await load()
  await router.push('/passport')
}
async function remove(r) {
  if (!window.confirm(r.marathonName + ' 인증을 삭제하면 도장과 리뷰의 인증 배지도 사라져요. 삭제할까요?')) return
  deleting.value = true
  try {
    await deleteMyMarathonVerification(r.marathonId)
    await load()
  } catch (e) {
    error.value = e.message
  } finally {
    deleting.value = false
  }
}
</script>

<template>
  <p v-if="loading" role="status">인증 기록을 불러오고 있어요.</p>
  <p v-else-if="error" role="alert">{{ error }} <button class="btn" @click="load">다시 시도</button></p>
  <div v-else-if="managing" class="leaves">
    <section class="leaf">
      <div class="folio">도장 찍기</div>
      <p>종료된 대회 중 캘박한 대회를 먼저 보여드려요.</p>
      <input type="search" v-model="query" aria-label="종료된 대회 검색" placeholder="대회명으로 검색" />
      <MarathonVerificationBox v-if="selected" :key="selected.marathonId" :marathon-id="selected.marathonId"
        :marathon-name="selected.name" @verified="verified" />
      <p v-if="!matches.length">인증할 대회가 없어요.</p>
      <div class="register">
        <button v-for="r in matches" :key="r.marathonId" class="entry"
          :aria-pressed="selected?.marathonId === r.marathonId" @click="selected = r">
          {{ r.name }} <small>{{ r.eventDate }} {{ ids.includes(r.marathonId) ? ' · 캘박' : '' }}</small>
        </button>
      </div>
    </section>
    <section class="leaf">
      <div class="folio">찍은 도장 · {{ records.length }}개</div>
      <div class="register">
        <div class="entry" v-for="r in records" :key="r.marathonId">
          <RouterLink :to="'/marathons/'+r.marathonId"><strong>{{ r.marathonName }}</strong></RouterLink>
          <small>{{ r.marathonStartDate }} {{ r.finishTime }}</small>
          <div class="row">
            <RouterLink :to="reviewWriteRoute(r)">여행기 쓰기 ↗</RouterLink>
            <button class="btn" :disabled="deleting" @click="remove(r)">인증 삭제</button>
          </div>
        </div>
      </div>
      <RouterLink :to="'/runners/'+authState.member.id">내 공개 인증 페이지 ↗</RouterLink>
    </section>
  </div>
  <template v-else>
    <div class="leaves">
      <section class="leaf" v-for="side in [0,1]" :key="side">
        <div class="folio">{{ side ? 'FINISHER VISAS · 완주 '+records.length+'회' : '나의 완주 도장' }}</div>
        <div class="sheet">
          <RouterLink v-for="r in spread.filter((_,i) => i%2 === side)" :key="r.marathonId"
            :to="'/marathons/'+r.marathonId" class="stamp" :class="{ fresh: r.marathonId === fresh }">
            <small>★ FINISHER ★</small>
            <b>{{ r.marathonName }}</b>
            <span>{{ courseNames[r.courseType] || r.courseType }} {{ r.finishTime }}</span>
            <small>{{ r.marathonStartDate }}</small>
          </RouterLink>
        </div>
        <RouterLink v-if="!side" class="btn" to="/passport/manage">＋ 완주 도장 찍기</RouterLink>
      </section>
    </div>
    <div v-if="records.length > 8" class="row">
      <button class="btn" :disabled="!page" @click="page--">이전 도장</button>
      {{ page+1 }} / {{ Math.ceil(records.length/8) }}
      <button class="btn" :disabled="(page+1)*8 >= records.length" @click="page++">다음 도장</button>
    </div>
  </template>
</template>

<style scoped>
.sheet { display: grid; grid-template-columns: repeat(2,minmax(0,1fr)); align-items: center; gap: 28px 8%; padding: 30px 0; min-height: 260px;
  background: repeating-radial-gradient(circle,#0000 0 7px,#906c3514 8px,#0000 9px); }
.stamp { display: grid; align-content: center; text-align: center; aspect-ratio: 1; padding: 12% 8%; color: var(--red);
  border: 5px double; border-radius: 50%; transform: rotate(-7deg); font: bold clamp(12px,1.25vw,16px) Georgia,var(--serif); overflow-wrap: anywhere; }
.stamp b { border-block: 1px solid; padding: 6px 0; margin: 5px 0; }
.stamp:nth-child(even) { color: var(--pine); border-radius: 18px; transform: rotate(6deg); }
@media(prefers-reduced-motion:no-preference) {
  .fresh { animation: stamp .45s ease-out; }
  @keyframes stamp { from { scale: 1.5; opacity: 0; } 70% { scale: .94; } }
}
.register { max-height: 480px; overflow: auto; margin: 12px 0; }
input, button.entry { width: 100%; text-align: left; font: inherit; padding: 12px; }
button.entry { background: transparent; border: none; cursor: pointer; }
button.entry[aria-pressed=true], button.entry:hover { background: var(--paper-soft); color: var(--red); }
@media(max-width:800px) { .sheet:empty { min-height: 0; padding: 0; } }
</style>
