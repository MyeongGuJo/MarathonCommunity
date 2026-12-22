<script setup>
import { computed, ref } from 'vue'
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
const months = computed(() => [...new Set(props.races.map(r => r.eventDate?.slice(0,7)).filter(Boolean))].sort())
const monthly = computed(() => props.races.filter(r => r.eventDate?.startsWith(month.value))
  .sort((a,b) => a.eventDate.localeCompare(b.eventDate)))
const shown = computed(() => monthly.value.filter(r => !selected.value || r.eventDate === selected.value))
const undated = computed(() => props.races.filter(r => !r.eventDate))
function day(d) {
  return month.value + '-' + String(d).padStart(2,'0')
}
function count(d) {
  return monthly.value.filter(r => r.eventDate === day(d)).length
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
        <button v-for="d in length" :key="d" :class="{ marked: count(d), today: day(d) === today }"
          :aria-label="day(d) + ' 저장 ' + count(d) + '건'" :aria-pressed="selected === day(d)"
          @click="selected = selected === day(d) ? '' : day(d)">
          {{ d }}<sup v-if="count(d)>1">{{ count(d) }}</sup>
        </button>
      </div>
      <div class="row legend">● 저장한 대회 날짜　◌ 오늘 <button @click="jump(today.slice(0,7))">이번 달</button></div>
    </section>
    <section class="leaf">
      <div class="folio">저장한 대회 · 총 {{ races.length }}개</div>
      <h2>{{ selected ? Number(selected.slice(-2))+'일' : Number(month.slice(-2))+'월' }} 대회 {{ shown.length }}개</h2>
      <button v-if="selected" @click="selected = ''">한 달 전체 보기</button>
      <p v-if="!shown.length">저장한 대회가 없어요. <RouterLink to="/">대회 찾기 ↗</RouterLink></p>
      <div v-for="r in [...shown, ...undated]" :key="r.marathonId" class="row entry">
        <RouterLink :to="'/marathons/'+r.marathonId">
          <strong>{{ r.name }}</strong>
          <small>{{ r.eventDate || '날짜 미정' }} · {{ statusDisplay(r.status).label }}{{ countdown(r.eventDate) }}</small>
          <small>{{ r.location }}</small>
        </RouterLink>
        <div class="tools">
          <RouterLink v-if="r.status === 'FINISHED'" :to="{ path: '/passport/manage', query: { race: r.marathonId } }">도장 관리</RouterLink>
          <button class="btn" :disabled="pending" :aria-label="r.name+' 저장 해제'" @click="$emit('remove',r.marathonId)">해제</button>
        </div>
      </div>
      <div class="months">
        <button v-for="m in months.filter(m => m !== month)" :key="m" @click="jump(m)">{{ m }} ↗</button>
      </div>
    </section>
  </div>
</template>

<style scoped>
button { cursor: pointer; }
button:not(.btn) { border: none; background: transparent; color: inherit; font: inherit; padding: 6px; }
.month { font: bold 32px Georgia; margin: 16px 0; }
.grid { display: grid; grid-template-columns: repeat(7,1fr); text-align: center; gap: 4px; font: 17px Georgia; }
.grid span { font: 13px sans-serif; padding: 10px 0; color: var(--muted); }
.grid button { height: 42px; border-radius: 24px; }
.grid .marked { color: white; background: var(--red); }
.grid .today { border: 1px dashed currentColor; }
.grid button:hover, .grid button[aria-pressed=true] { outline: 2px solid var(--ink); }
.legend, .months { margin-top: 24px; color: var(--red); font-size: 14px; }
.tools { display: grid; gap: 6px; flex-shrink: 0; color: var(--red); font-size: 14px; }
h2 { margin: 24px 0 12px; }
</style>
