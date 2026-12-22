<script setup>
import { computed, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import { statusDisplay, useTodayKst } from '../services/raceStatus'

const props = defineProps({ races: Array, pending: Boolean })
defineEmits(['remove'])
const route = useRoute()
const today = useTodayKst()
const initial = props.races.find(r => r.marathonId === Number(route.query.race))
const month = ref((initial?.eventDate || today.value).slice(0, 7))
const selected = ref('')
const start = computed(() => new Date(month.value + '-01T00:00:00Z'))
const length = computed(() => new Date(Date.UTC(start.value.getUTCFullYear(), start.value.getUTCMonth()+1, 0)).getUTCDate())
const types = [
  { key: 'eventDate', label: '대회일', symbol: '●' },
  { key: 'regStartDate', label: '접수 시작', symbol: '▲' },
  { key: 'regEndDate', label: '접수 마감', symbol: '■' },
  { key: 'freeCancellationDate', label: '무료 취소 마감', symbol: '◆' },
]
const entries = computed(() => props.races.flatMap(race => {
  const dates = new Map()
  for (const type of types) {
    const date = race[type.key]
    if (!date || (type.key !== 'eventDate' && ['CANCELLED','POSTPONED'].includes(race.status))) continue
    if (!dates.has(date)) dates.set(date, { date, race, events: [] })
    dates.get(date).events.push(type)
  }
  return [...dates.values()]
}).sort((a,b) => a.date.localeCompare(b.date)))
const months = computed(() => [...new Set(entries.value.map(e => e.date.slice(0,7)))])
const monthly = computed(() => entries.value.filter(e => e.date.startsWith(month.value)))
const shown = computed(() => monthly.value.filter(e => !selected.value || e.date === selected.value))
const undated = computed(() => props.races.filter(r => !r.eventDate))
const hovered = ref(null)
const focused = ref(null)
const active = computed(() => hovered.value ?? focused.value)

function highlight(race, date, events) {
  const item = { id: race.marathonId, date, events }
  return {
    mouseenter: () => { hovered.value = item },
    mouseleave: () => { hovered.value = null },
    focusin: () => { focused.value = item },
    focusout: () => { focused.value = null },
  }
}
watch([month, selected, () => props.races], () => {
  hovered.value = focused.value = null
})
const days = computed(() => Array.from({ length: length.value }, (_, i) => {
  const date = day(i+1)
  const items = monthly.value.filter(e => e.date === date)
  const marks = types.filter(type => items.some(e => e.events.includes(type)))
  return { date, count: items.length, marks }
}))
function day(d) {
  return month.value + '-' + String(d).padStart(2,'0')
}
function jump(value) {
  selected.value = ''
  month.value = value
}
function shift(delta) {
  const date = new Date(start.value)
  date.setUTCMonth(date.getUTCMonth() + delta)
  jump(date.toISOString().slice(0,7))
}
function countdown(date) {
  const days = (Date.parse(date) - Date.parse(today.value)) / 86400000
  return days < 0 ? '' : days ? ' · D-' + days : ' · D-Day'
}
</script>

<template>
  <div class="leaves">
    <section class="leaf">
      <div class="folio">RACE CALENDAR</div>
      <div class="row month">
        <button aria-label="이전 달" @click="shift(-1)">‹</button>
        {{ month.replace('-', ' . ') }}
        <button aria-label="다음 달" @click="shift(1)">›</button>
      </div>
      <div class="grid">
        <span v-for="w in '일월화수목금토'" :key="w">{{ w }}</span>
        <i v-for="n in start.getUTCDay()" :key="'blank'+n" />
        <button v-for="({date, count, marks}, i) in days" :key="date"
          :class="{ marked: count, today: date === today, related: active?.date === date }"
          :aria-label="date + ' 저장 ' + count + '건'" :aria-pressed="selected === date"
          :title="marks.map(t => t.label).join(' · ')"
          @click="selected = selected === date ? '' : date">
          {{ i+1 }}
          <span class="marks" aria-hidden="true">
            <i v-for="t in marks" :key="t.key" :class="[t.key, { muted: active?.date === date && !active.events.includes(t) }]">{{ t.symbol }}</i>
          </span>
          <small v-if="count > 1">{{ count }}건</small>
        </button>
      </div>
      <div class="legend">
        <span v-for="t in types" :key="t.key"><i :class="t.key">{{ t.symbol }}</i> {{ t.label }}</span>
        <span>◌ 오늘</span>
        <button @click="jump(today.slice(0,7))">이번 달</button>
      </div>
      <small class="hint">무료 취소 마감은 기한이 명시된 경우에만 표시해요. 마감 시각과 조건은 대회 공지를 확인해 주세요.</small>
    </section>
    <section class="leaf agenda">
      <div class="folio">저장한 대회 · 총 {{ races.length }}개</div>
      <h2>{{ selected ? Number(selected.slice(-2))+'일' : Number(month.slice(-2))+'월' }} 일정 {{ shown.length }}건</h2>
      <button v-if="selected" @click="selected = ''">한 달 전체 보기</button>
      <div :key="selected || month" class="schedule-list" role="region" aria-label="저장한 대회 일정">
        <p v-if="!shown.length">이 기간에는 일정이 없어요. <RouterLink to="/">대회 찾기 ↗</RouterLink></p>
        <div v-for="{race:r,date,events} in shown" :key="date+'-'+r.marathonId" class="row entry"
          :class="{ related: active?.id === r.marathonId && active.date === date }" v-on="highlight(r,date,events)">
          <RouterLink :to="'/marathons/'+r.marathonId">
            <div class="when">{{ date }}{{ countdown(date) }}</div>
            <span v-for="t in events" :key="t.key" class="tag"><i :class="t.key">{{ t.symbol }}</i> {{ t.label }}</span>
            <strong>{{ r.name }}</strong>
            <small>{{ statusDisplay(r.status).label }} · {{ r.location || '장소 미정' }}</small>
          </RouterLink>
          <div class="tools">
            <RouterLink v-if="r.status === 'FINISHED'" :to="{ path: '/passport/manage', query: { race: r.marathonId } }">도장 관리</RouterLink>
            <button class="btn" :disabled="pending" :aria-label="r.name+' 저장 해제'" @click="$emit('remove',r.marathonId)">해제</button>
          </div>
        </div>
        <template v-if="!selected && undated.length">
          <h3>대회일 미정</h3>
          <div v-for="r in undated" :key="r.marathonId" class="row entry"
            :class="{ related: active?.id === r.marathonId && !active.date }" v-on="highlight(r)">
            <RouterLink :to="'/marathons/'+r.marathonId">{{ r.name }}</RouterLink>
            <button class="btn" :disabled="pending" @click="$emit('remove',r.marathonId)">해제</button>
          </div>
        </template>
        <div class="months">
          <button v-for="m in months.filter(m => m !== month)" :key="m" @click="jump(m)">{{ m }} ↗</button>
        </div>
      </div>
    </section>
  </div>
</template>

<style scoped>
.agenda { display: flex; flex-direction: column; min-height: 0; }
.schedule-list { min-height: 0; overflow-y: auto; padding: 3px 10px 3px 3px; }
.schedule-list::-webkit-scrollbar { width: 8px; }
.schedule-list::-webkit-scrollbar-button { display: none; height: 0; }
.schedule-list::-webkit-scrollbar-track { background: linear-gradient(var(--line),var(--line)) center / 1px 100% no-repeat; }
.schedule-list::-webkit-scrollbar-thumb {
  background: #967853;
  border: 2px solid transparent;
  background-clip: padding-box;
  border-radius: 8px;
}
.schedule-list::-webkit-scrollbar-thumb:hover { background-color: var(--red-deep); }
@supports not selector(::-webkit-scrollbar) {
  .schedule-list { scrollbar-width: thin; scrollbar-color: #967853 transparent; }
}
.agenda .schedule-list .entry { padding-inline: 10px; }
.entry.related { background: #e6d8b8; box-shadow: inset 3px 0 var(--red); }
.grid .related { background: #e6d8b8; box-shadow: inset 0 0 0 2px var(--red); }
.marks .muted { opacity: .32; }
button { cursor: pointer; }
button:not(.btn) { border: none; background: transparent; color: inherit; font: inherit; padding: 6px; }
.month { font: bold 32px Georgia; margin: 16px 0; }
.grid { display: grid; grid-template-columns: repeat(7,minmax(0,1fr)); text-align: center; gap: 4px; font: 17px Georgia; }
.grid > span { font: 13px sans-serif; padding: 10px 0; color: var(--muted); }
.grid button { display: flex; flex-direction: column; align-items: center; height: 60px; border-radius: 8px; padding: 5px 0; }
.grid .marked { background: var(--paper-soft); font-weight: bold; }
.grid .marks { display: flex; font: 9px/13px sans-serif; }
.grid small { font: bold 11px/15px var(--sans); color: var(--red); }
i { font-style: normal; }
.eventDate { color: var(--red); }
.regStartDate { color: var(--pine); }
.regEndDate { color: #37486a; }
.freeCancellationDate { color: #87510b; }
.legend { display: flex; gap: 6px 12px; align-items: center; flex-wrap: wrap; }
.hint { display: block; color: var(--muted); margin-top: 10px; }
.when { font: bold 14px Georgia,var(--sans); margin-bottom: 6px; }
.tag { font-size: 13px; margin-right: 8px; }
.entry strong { display: block; }
.grid .today { border: 1px dashed currentColor; }
.grid button:hover, .grid button[aria-pressed=true] { outline: 2px solid var(--ink); }
.legend, .months { margin-top: 24px; color: var(--red); font-size: 14px; }
.tools { display: grid; gap: 6px; flex-shrink: 0; color: var(--red); font-size: 14px; }
.agenda h2 { margin: 14px 0 12px; }
</style>
