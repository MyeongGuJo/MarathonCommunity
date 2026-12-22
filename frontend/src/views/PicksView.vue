<script setup>
import { computed, ref, watch } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import CoastIllustration from '../components/CoastIllustration.vue'
import QuickCalendar from '../components/QuickCalendar.vue'
import { authState, marathonPicksRequest, runningPreferencesRequest } from '../services/api'
import { courseNames, ratingFields } from '../services/reviewRating'
import { regions } from '../services/runningRegions'
import { statusDisplay, useTodayKst } from '../services/raceStatus'

const goals = [
  { goal: 'FINISH', priority: 'BEGINNER', key: 'beginner', label: '첫 완주' },
  { goal: 'RECORD', priority: 'PERSONAL_BEST', key: 'personalBest', label: '기록 경신' },
  { goal: 'TRAVEL', priority: 'SCENERY', key: 'scenery', label: '풍경 즐기기' },
]
const route = useRoute()
const router = useRouter()
const today = useTodayKst()
const profile = ref({})
const profileError = ref(false)
const ready = ref(false)
const loading = ref(true)
const failed = ref(false)
const races = ref([])
const comparing = computed(() => route.query.compare === '1' && races.value.length > 1)
const focus = computed(() => goals.find(g => g.goal === (route.query.goal || profile.value.goal)) || goals[0])
const region = computed(() => route.query.region ?? profile.value.preferredRegion ?? '')
const course = computed(() => route.query.course ?? profile.value.courseType ?? '')

function change(options) {
  router.replace({ query: { goal: focus.value.goal, region: region.value, course: course.value, ...options } })
}

watch(() => authState.member?.id, async (id, _, cleanup) => {
  let stale = false
  cleanup(() => { stale = true })
  ready.value = false
  profile.value = {}
  profileError.value = false
  if (id) {
    try {
      const data = await runningPreferencesRequest()
      if (!stale) profile.value = data || {}
    } catch {
      if (!stale) profileError.value = true
    }
  }
  if (!stale) ready.value = true
}, { immediate: true })

const retry = ref(0)
watch([ready, focus, region, course, today, retry], async (_, previous, cleanup) => {
  races.value = []
  failed.value = false
  loading.value = true
  if (!ready.value) return
  const controller = new AbortController()
  cleanup(() => controller.abort())
  try {
    const data = await marathonPicksRequest({
      priority: focus.value.priority, region: region.value, course: course.value,
    }, controller.signal)
    if (!controller.signal.aborted) races.value = data
  } catch {
    if (!controller.signal.aborted) failed.value = true
  } finally {
    if (!controller.signal.aborted) loading.value = false
  }
}, { immediate: true })

function compareInChat() {
  const names = races.value.map(r => r.name + ' (' + r.startDate + ', ' + (courseNames[r.courseType] || '종목 미정') + ')')
  const message = names.join(', ') + ' 중 ' + focus.value.label + '에 적합한 대회를 참가비와 지난 후기까지 비교해 추천해 줘.'
  router.push({ path: '/ai-chat', state: { pickComparison: {
    message, ids: races.value.map(r => r.marathonId),
  } } })
}

function detail(race) {
  return { path: '/marathons/' + race.marathonId, query: { courseId: race.courseId ?? undefined } }
}
function fee(race) {
  return race.price == null ? '참가비 미정' : race.price.toLocaleString('ko-KR') + '원'
}
function score(race, key) {
  return race.match.rating?.[key]?.toFixed(1) ?? '—'
}
function source({ year, courseType, ratingCount }) {
  return year + '년 ' + (courseNames[courseType] || '대회 전체') + ' 평가 ' + ratingCount + '건'
}
</script>

<template>
  <div class="links">
    <RouterLink to="/">← 대회 목록</RouterLink>
    <RouterLink to="/ai-chat">AI 가이드에게 물어보기 ↗</RouterLink>
  </div>
  <div class="guide atlas-book">
    <aside class="binding">
      <div class="frame">
        <small>KOREA · RUNNER’S GUIDE</small>
        <div><h1>RUNCHELIN</h1><strong>달리는 여행자를 위한 안내서</strong></div>
        <div class="illustration"><CoastIllustration /></div>
        <RouterLink to="/passport/preferences">내 러닝 취향 설정 ↗</RouterLink>
      </div>
    </aside>
    <section class="sheet">
      <b class="folio">{{ comparing ? '02　/　SIDE BY SIDE' : '01　/　RUNNER’S GUIDE' }}</b>
      <h2>{{ comparing ? '추천 대회 비교' : '이번엔 어떻게 달리고 싶나요?' }}</h2>
      <p v-if="profileError" role="status">취향을 불러오지 못했어요. 직접 조건을 골라 주세요.</p>
      <template v-if="!comparing">
        <div class="goals">
          <button v-for="g in goals" :key="g.goal" :aria-pressed="focus === g"
            @click="change({ goal: g.goal })">{{ g.label }}</button>
        </div>
        <div class="filters">
          <select aria-label="참가 지역" :value="region" @change="change({ region: $event.target.value })">
            <option value="">전국</option>
            <option v-for="r in regions" :key="r">{{ r }}</option>
          </select>
          <select aria-label="참가 거리" :value="course" @change="change({ course: $event.target.value })">
            <option value="">모든 거리</option>
            <option v-for="(name, key) in courseNames" :key="key" :value="key">{{ name }}</option>
          </select>
        </div>
      </template>
      <div v-else class="criteria">
        <strong>{{ focus.label }} · {{ region || '전국' }} · {{ courseNames[course] || '모든 거리' }}</strong>
        <button type="button" class="back" @click="change({})">← 조건 변경</button>
      </div>
      <p role="status" v-if="loading">대회를 찾고 있어요…</p>
      <p v-else-if="failed" role="alert">추천을 불러오지 못했어요. <button @click="retry++">다시 시도</button></p>
      <p v-else-if="!races.length" role="status">
        조건에 맞는 대회가 없어요. <button v-if="course || region" @click="change({ region: '', course: '' })">지역·거리 초기화</button>
      </p>
      <template v-else>
        <p>지난 회차 {{ ratingFields.find(f => f.key === focus.key).label }} 순 · 5점 만점</p>
        <template v-if="!comparing">
          <div v-for="(race, i) in races" :key="race.marathonId" class="pick-row">
            <RouterLink :to="detail(race)" class="pick">
              <em>0{{ i + 1 }}</em>
              <span><strong>{{ race.name }} ↗</strong>
                <small>{{ race.startDate }} · {{ race.region || '지역 미정' }} · {{ statusDisplay(race.status).label }}</small>
                <small>{{ courseNames[race.courseType] || '종목 미정' }} · {{ fee(race) }}</small>
                <small v-if="race.match.rating">{{ source(race.match.rating) }}</small>
              </span>
              <b>{{ race.match.rating ? '★ ' + score(race, focus.key) : '평가 없음' }}</b>
            </RouterLink>
            <QuickCalendar :id="race.marathonId" :name="race.name" />
          </div>
          <button v-if="races.length > 1" class="action" @click="change({ compare: '1' })">추천 대회 {{ races.length }}곳 비교하기 →</button>
          <RouterLink v-else class="action" :to="detail(races[0])">대회 상세 보기 →</RouterLink>
        </template>
        <template v-else>
          <small class="swipe">표를 옆으로 밀어 다른 대회도 확인해 보세요.</small>
          <div class="scroll" tabindex="0" role="region" aria-label="추천 대회 비교표">
            <table>
              <thead><tr><th scope="col">대회</th><th scope="col" v-for="r in races" :key="r.marathonId">
                <RouterLink :to="detail(r)">{{ r.name }} ↗</RouterLink>
              </th></tr></thead>
              <tbody>
                <tr v-for="(key, label) in { 개최일: 'startDate', 지역: 'region' }" :key="key">
                  <th scope="row">{{ label }}</th><td v-for="r in races" :key="r.marathonId">{{ r[key] || '미정' }}</td>
                </tr>
                <tr><th scope="row">접수</th><td v-for="r in races" :key="r.marathonId">{{ statusDisplay(r.status).label }}</td></tr>
                <tr><th scope="row">종목</th><td v-for="r in races" :key="r.marathonId">{{ courseNames[r.courseType] || '미정' }}</td></tr>
                <tr><th scope="row">참가비</th><td v-for="r in races" :key="r.marathonId">{{ fee(r) }}</td></tr>
                <tr><th scope="row">지난 후기</th><td v-for="r in races" :key="r.marathonId">
                  <RouterLink v-if="r.match.rating" :to="'/marathons/' + r.match.rating.sourceId + '/reviews'">{{ source(r.match.rating) }} ↗</RouterLink>
                  <span v-else>평가 없음</span>
                </td></tr>
                <tr v-for="g in goals" :key="g.goal" :class="{ highlight: g === focus }">
                  <th scope="row">{{ g.label }}</th><td v-for="r in races" :key="r.marathonId">{{ score(r, g.key) }}</td>
                </tr>
              </tbody>
            </table>
          </div>
          <button class="action" @click="compareInChat">AI에게 대회 {{ races.length }}곳 비교 요청하기 →</button>
        </template>
      </template>
    </section>
  </div>
</template>

<style scoped>
.links, .goals, .filters { display: flex; justify-content: space-between; gap: 10px; margin-bottom: 14px; }
.links, .folio, .pick b, table a { color: var(--red); font-weight: 700; }
.links, .back, p { font-size: 13px; }
.guide {
  display: grid;
  grid-template-columns: 1fr 1fr;
}
.sheet { min-width: 0; padding: clamp(24px, 3vw, 46px); }
.folio { font: bold 12px Georgia, serif; letter-spacing: .13em; }
h2 { margin: 14px 0 24px; padding-bottom: 14px; border-bottom: 2px solid var(--red); font: bold clamp(21px, 2vw, 28px) var(--serif); }
button, select { cursor: pointer; background: transparent; border: 1px solid #ae9974; padding: 10px 6px; font: 600 14px var(--sans); color: var(--ink); }
.goals button, select { flex: 1; min-width: 0; }
button[aria-pressed=true] { background: var(--pine); color: white; border-color: var(--pine); }
.criteria { display: flex; align-items: center; justify-content: space-between; gap: 8px; flex-wrap: wrap; font-size: 15px; }
.back { padding: 6px 10px; border: 1px solid #b89c78; color: var(--red-deep); background: transparent; }
.back:hover, .back:focus-visible { border-color: var(--red-deep); background: var(--paper-soft); }
.criteria + p { margin: 4px 0 8px; }
p, .pick small { color: var(--muted); line-height: 1.65; }
.pick-row { display: flex; gap: 10px; border-bottom: 1px solid var(--line); }
.pick { flex: 1; display: grid; grid-template-columns: auto 1fr auto; align-items: center; gap: 14px; padding: 16px 0; }
.pick em { font: italic 22px Georgia; color: var(--red); }
.pick small { display: block; font-size: 12px; }
.pick strong { display: block; margin-bottom: 6px; font: bold 17px var(--serif); }
.pick b { font-size: 14px; }
.action { display: block; text-align: center; padding: 14px; margin-top: 26px; width: 100%; background: var(--red); color: white; font: bold 15px var(--sans); border: none; }
.action:hover { background: var(--red-deep); color: white; }
.scroll { overflow-x: auto; }
.swipe { display: none; }
@media (max-width: 460px) {
  .swipe { display: block; color: var(--muted); font-size: 12px; margin-bottom: 10px; }
}
table { width: 100%; border-collapse: collapse; font-size: 13px; text-align: center; word-break: keep-all; }
th, td { min-width: 96px; padding: 12px 4px; border-bottom: 1px solid var(--line); }
th:first-child { min-width: 76px; position: sticky; left: 0; background: var(--paper); text-align: left; }
.highlight, .highlight th:first-child { background: #e9d7b5; color: var(--red-deep); font-weight: 700; }
@media (min-width: 791px) {
  .links { height: 43px; margin: 0; align-items: center; }
  .guide { grid-template-rows: var(--page-height); }
  .sheet { padding-block: 18px 20px; overflow-y: auto; }
  h2 { margin: 8px 0 16px; padding-bottom: 10px; }
  .action { margin-top: 18px; }
  th, td { padding-block: 9px; }
}
@media (min-width: 791px) and (max-width: 960px) {
  .links { height: 87px; }
}
@media (max-width: 790px) {
  .guide { grid-template-columns: 100%; }
  .binding { display: none; }
  .sheet { padding: 24px 16px; }
  .pick { gap: 8px; }
  .pick em { font-size: 16px; }
  .pick strong { font-size: 15px; }
  .goals { gap: 5px; }
  .goals button { font-size: 13px; padding-inline: 2px; }
}
</style>
