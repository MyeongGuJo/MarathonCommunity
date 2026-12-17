<script setup>
import { computed, onMounted, ref } from 'vue'
import { RouterLink } from 'vue-router'
import CoastIllustration from '../components/CoastIllustration.vue'
import { marathonOptionsRequest } from '../services/api'

const INITIAL_VISIBLE_COUNT = 5
const REGION_PREFIXES = [
  ['서울', '서울'],
  ['부산', '부산'],
  ['대구', '대구'],
  ['인천', '인천'],
  ['광주', '광주'],
  ['대전', '대전'],
  ['울산', '울산'],
  ['세종', '세종'],
  ['경기', '경기'],
  ['강원', '강원'],
  ['충청북', '충북'],
  ['충북', '충북'],
  ['충청남', '충남'],
  ['충남', '충남'],
  ['전라북', '전북'],
  ['전북', '전북'],
  ['전라남', '전남'],
  ['전남', '전남'],
  ['경상북', '경북'],
  ['경북', '경북'],
  ['경상남', '경남'],
  ['경남', '경남'],
  ['제주', '제주'],
]

const races = ref([])
const loading = ref(true)
const errorMessage = ref('')
const selectedRegion = ref('전체')
const showAll = ref(false)

function extractRegion(location) {
  const text = (location || '').trim()
  if (!text) return ''
  for (const [prefix, label] of REGION_PREFIXES) {
    if (text.startsWith(prefix)) return label
  }
  return text.split(/\s+/)[0]
}

function formatMonthDay(eventDate) {
  if (!eventDate || typeof eventDate !== 'string') return '--.--'
  const match = eventDate.match(/^\d{4}-(\d{2})-(\d{2})/)
  if (!match) return eventDate
  return `${match[1]}.${match[2]}`
}

function extractYear(eventDate) {
  if (!eventDate || typeof eventDate !== 'string') return ''
  const match = eventDate.match(/^(\d{4})/)
  return match ? match[1] : ''
}

const featuredRace = computed(() => {
  if (!races.value.length) return null
  const today = new Date().toISOString().slice(0, 10)
  const upcoming = races.value.find((race) => race.eventDate && race.eventDate >= today)
  return upcoming || races.value[0]
})

const coverSeasonLabel = computed(() => {
  const year = extractYear(featuredRace.value?.eventDate) || String(new Date().getFullYear())
  return `KOREA · ${year}`
})

const regionChips = computed(() => {
  const counts = new Map()
  for (const race of races.value) {
    const region = extractRegion(race.location)
    if (!region) continue
    counts.set(region, (counts.get(region) || 0) + 1)
  }
  const sorted = [...counts.entries()]
    .sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0], 'ko'))
    .map(([region]) => region)
  return ['전체', ...sorted.slice(0, 8)]
})

const filteredRaces = computed(() => {
  if (selectedRegion.value === '전체') return races.value
  return races.value.filter((race) => extractRegion(race.location) === selectedRegion.value)
})

const visibleRaces = computed(() =>
  showAll.value ? filteredRaces.value : filteredRaces.value.slice(0, INITIAL_VISIBLE_COUNT),
)

const hasMoreRaces = computed(() => filteredRaces.value.length > INITIAL_VISIBLE_COUNT)

function selectRegion(region) {
  selectedRegion.value = region
  showAll.value = false
}

async function loadRaces() {
  loading.value = true
  errorMessage.value = ''
  try {
    const data = await marathonOptionsRequest()
    races.value = Array.isArray(data) ? data : []
  } catch (error) {
    errorMessage.value = error.message || '대회 목록을 불러오지 못했습니다.'
  } finally {
    loading.value = false
  }
}

onMounted(loadRaces)
</script>

<template>
  <div class="atlas">
    <section class="binding">
      <div class="frame">
        <small>{{ coverSeasonLabel }}</small>
        <div>
          <h1>RUNCHELIN</h1>
          <strong>달리는 여행자를 위한 안내서</strong>
        </div>
        <RouterLink
          :to="featuredRace ? `/marathons/${featuredRace.marathonId}` : '/ai-chat'"
          class="illustration"
          :aria-label="featuredRace ? `${featuredRace.name} 보기` : 'AI 대회 추천 보기'"
        >
          <CoastIllustration />
        </RouterLink>
        <RouterLink v-if="featuredRace" :to="`/marathons/${featuredRace.marathonId}`">
          {{ featuredRace.name }} &nbsp; ↗
        </RouterLink>
        <RouterLink v-else to="/ai-chat">
          AI 가이드에게 대회 추천받기 &nbsp; ↗
        </RouterLink>
      </div>
    </section>

    <section class="index-page">
      <div class="bar">
        <b>지역별 대회 색인</b>
        <span>{{ filteredRaces.length.toLocaleString('ko-KR') }}개 대회</span>
      </div>

      <div v-if="regionChips.length > 1" class="chips" role="group" aria-label="지역 필터">
        <button
          v-for="region in regionChips"
          :key="region"
          type="button"
          :class="{ selected: selectedRegion === region }"
          @click="selectRegion(region)"
        >
          {{ region }}
        </button>
      </div>

      <h2>어디로 달려볼까요?</h2>

      <div v-if="loading" class="state-box">대회 색인을 펼치고 있습니다.</div>
      <div v-else-if="errorMessage" class="state-box">
        <p>{{ errorMessage }}</p>
        <button type="button" class="btn" @click="loadRaces">다시 시도</button>
      </div>
      <div v-else-if="filteredRaces.length === 0" class="state-box">
        등록된 대회가 없습니다.
      </div>
      <div v-else id="destinations">
        <RouterLink
          v-for="race in visibleRaces"
          :key="race.marathonId"
          class="line"
          :to="`/marathons/${race.marathonId}`"
        >
          <span class="date">{{ formatMonthDay(race.eventDate) }}</span>
          <div>
            <strong>{{ race.name }}</strong>
            <small>{{ extractRegion(race.location) || race.location || '지역 미정' }}</small>
          </div>
          ↗
        </RouterLink>

        <button
          v-if="hasMoreRaces"
          type="button"
          class="more-link"
          @click="showAll = !showAll"
        >
          {{ showAll ? '접기' : `전체 ${filteredRaces.length}개 대회 보기` }}
        </button>
      </div>

      <RouterLink to="/ai-chat" class="btn primary">AI 가이드에게 추천받기 ↗</RouterLink>
      <div class="row">
        <RouterLink to="/community">러너 여행기 →</RouterLink>
        <RouterLink to="/community/write">여행기 쓰기 →</RouterLink>
      </div>
    </section>
  </div>
</template>

<style scoped>
.more-link {
  display: block;
  width: 100%;
  padding: 12px 0;
  border-bottom: 1px solid var(--line);
  font-size: 13px;
  font-weight: 700;
  color: var(--muted);
  text-align: center;
}

.more-link:hover {
  color: var(--red);
}
</style>
