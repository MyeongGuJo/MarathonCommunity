<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import BookPageContent from '../components/BookPageContent.vue'
import BookPageTurn from '../components/BookPageTurn.vue'
import { marathonOptionsRequest } from '../services/api'

const RACES_PER_PAGE = 5
const RACES_PER_SPREAD = RACES_PER_PAGE * 2
const PAGE_TURN_DURATION_MS = 640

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
const currentPage = ref(1)

const isTurning = ref(false)
const turnDirection = ref('next')
const turnFromPage = ref(1)
const turnToPage = ref(1)
const peelHint = ref(false)
const bookTopRef = ref(null)

let turnTimer = null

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

function prefersReducedMotion() {
  return (
    typeof window !== 'undefined' &&
    typeof window.matchMedia === 'function' &&
    window.matchMedia('(prefers-reduced-motion: reduce)').matches
  )
}

function clearTurnTimer() {
  if (turnTimer !== null) {
    window.clearTimeout(turnTimer)
    turnTimer = null
  }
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

// Structured so future search/additional filters can be composed here cleanly
const filteredRaces = computed(() => {
  if (selectedRegion.value === '전체') return races.value
  return races.value.filter((race) => extractRegion(race.location) === selectedRegion.value)
})

// Spread 1: Left Cover + Right 5 races
// Spread 2+: Left 5 races + Right 5 races (10 races per spread)
const totalPages = computed(() => {
  const count = filteredRaces.value.length
  if (count <= RACES_PER_PAGE) return 1
  return 1 + Math.ceil((count - RACES_PER_PAGE) / RACES_PER_SPREAD)
})

const hasPagination = computed(() => filteredRaces.value.length > RACES_PER_PAGE)

function getSpreadData(spread) {
  const safeSpread = Math.min(Math.max(1, spread), totalPages.value)
  if (safeSpread === 1) {
    const rightRaces = filteredRaces.value.slice(0, RACES_PER_PAGE)
    return {
      spread: 1,
      isCover: true,
      leftRaces: [],
      rightRaces,
      rightRangeLabel: rightRaces.length ? `1–${rightRaces.length}번 대회` : '0개 대회',
    }
  }

  const leftStart = RACES_PER_PAGE + (safeSpread - 2) * RACES_PER_SPREAD
  const rightStart = leftStart + RACES_PER_PAGE
  const leftRaces = filteredRaces.value.slice(leftStart, leftStart + RACES_PER_PAGE)
  const rightRaces = filteredRaces.value.slice(rightStart, rightStart + RACES_PER_PAGE)
  const rightRangeLabel = rightRaces.length
    ? `${rightStart + 1}–${rightStart + rightRaces.length}번 대회`
    : '마지막 장'

  return {
    spread: safeSpread,
    isCover: false,
    leftRaces,
    rightRaces,
    rightRangeLabel,
  }
}

// Which spread renders on each physical layer during idle vs 3D turn
const leftBaseSpread = computed(() => {
  if (!isTurning.value) return getSpreadData(currentPage.value)
  return turnDirection.value === 'next'
    ? getSpreadData(turnFromPage.value)
    : getSpreadData(turnToPage.value)
})

const rightBaseSpread = computed(() => {
  if (!isTurning.value) return getSpreadData(currentPage.value)
  return turnDirection.value === 'next'
    ? getSpreadData(turnToPage.value)
    : getSpreadData(turnFromPage.value)
})

const leafFrontSpread = computed(() =>
  turnDirection.value === 'next'
    ? getSpreadData(turnFromPage.value)
    : getSpreadData(turnToPage.value),
)

const leafBackSpread = computed(() =>
  turnDirection.value === 'next'
    ? getSpreadData(turnToPage.value)
    : getSpreadData(turnFromPage.value),
)

function scrollToBookTopIfNeeded() {
  const el = bookTopRef.value
  if (!el || typeof el.getBoundingClientRect !== 'function') return
  const rect = el.getBoundingClientRect()
  if (rect.top < 16) {
    el.scrollIntoView({
      behavior: prefersReducedMotion() ? 'auto' : 'smooth',
      block: 'start',
    })
  }
}

function goToPage(targetPage) {
  if (isTurning.value) return
  if (targetPage < 1 || targetPage > totalPages.value || targetPage === currentPage.value) return

  peelHint.value = false
  scrollToBookTopIfNeeded()

  if (prefersReducedMotion()) {
    currentPage.value = targetPage
    turnFromPage.value = targetPage
    turnToPage.value = targetPage
    return
  }

  turnDirection.value = targetPage > currentPage.value ? 'next' : 'prev'
  turnFromPage.value = currentPage.value
  turnToPage.value = targetPage
  currentPage.value = targetPage
  isTurning.value = true

  clearTurnTimer()
  turnTimer = window.setTimeout(() => {
    isTurning.value = false
    turnTimer = null
  }, PAGE_TURN_DURATION_MS)
}

function selectRegion(region) {
  clearTurnTimer()
  isTurning.value = false
  peelHint.value = false
  selectedRegion.value = region
  currentPage.value = 1
  turnFromPage.value = 1
  turnToPage.value = 1
}

function handleNextHover(hovering) {
  peelHint.value = hovering
}

function handleWindowKeydown(event) {
  if (!hasPagination.value || isTurning.value) return
  if (event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) return

  const target = event.target
  if (
    target &&
    (target.tagName === 'INPUT' ||
      target.tagName === 'TEXTAREA' ||
      target.tagName === 'SELECT' ||
      target.isContentEditable)
  ) {
    return
  }

  if (event.key === 'ArrowLeft' && currentPage.value > 1) {
    event.preventDefault()
    goToPage(currentPage.value - 1)
  } else if (event.key === 'ArrowRight' && currentPage.value < totalPages.value) {
    event.preventDefault()
    goToPage(currentPage.value + 1)
  }
}

async function loadRaces() {
  loading.value = true
  errorMessage.value = ''
  try {
    const data = await marathonOptionsRequest()
    races.value = Array.isArray(data) ? data : []
    currentPage.value = 1
  } catch (error) {
    errorMessage.value = error.message || '대회 목록을 불러오지 못했습니다.'
  } finally {
    loading.value = false
  }
}

onMounted(() => {
  loadRaces()
  window.addEventListener('keydown', handleWindowKeydown)
})

onBeforeUnmount(() => {
  clearTurnTimer()
  window.removeEventListener('keydown', handleWindowKeydown)
})
</script>

<template>
  <div ref="bookTopRef" class="home-atlas-book">
    <BookPageTurn
      :is-turning="isTurning"
      :direction="turnDirection"
      :peel-hint="peelHint"
      :can-turn-next="hasPagination && currentPage < totalPages"
      :can-turn-prev="hasPagination && currentPage > 1"
      @turn-next="goToPage(currentPage + 1)"
      @turn-prev="goToPage(currentPage - 1)"
    >
      <template #left-base>
        <BookPageContent
          side="left"
          :spread="leftBaseSpread.spread"
          :is-cover="leftBaseSpread.isCover"
          :races="leftBaseSpread.leftRaces"
          :total-count="filteredRaces.length"
          :featured-race="featuredRace"
          :cover-season-label="coverSeasonLabel"
          :region-chips="regionChips"
          :selected-region="selectedRegion"
          :has-pagination="hasPagination"
          :format-month-day="formatMonthDay"
          :extract-region="extractRegion"
          @select-region="selectRegion"
          @change-page="goToPage"
        />
      </template>

      <template #right-base>
        <BookPageContent
          side="right"
          :spread="rightBaseSpread.spread"
          :is-cover="false"
          :races="rightBaseSpread.rightRaces"
          :total-count="filteredRaces.length"
          :range-label="rightBaseSpread.rightRangeLabel"
          :region-chips="regionChips"
          :selected-region="selectedRegion"
          :loading="loading"
          :error-message="errorMessage"
          :current-page="currentPage"
          :total-pages="totalPages"
          :has-pagination="hasPagination"
          :is-turning="isTurning"
          :format-month-day="formatMonthDay"
          :extract-region="extractRegion"
          @select-region="selectRegion"
          @retry="loadRaces"
          @change-page="goToPage"
          @hover-next="handleNextHover"
        />
      </template>

      <template #leaf-front>
        <BookPageContent
          side="right"
          :spread="leafFrontSpread.spread"
          :is-cover="false"
          :is-static="true"
          :races="leafFrontSpread.rightRaces"
          :total-count="filteredRaces.length"
          :range-label="leafFrontSpread.rightRangeLabel"
          :region-chips="regionChips"
          :selected-region="selectedRegion"
          :current-page="leafFrontSpread.spread"
          :total-pages="totalPages"
          :has-pagination="hasPagination"
          :is-turning="true"
          :format-month-day="formatMonthDay"
          :extract-region="extractRegion"
        />
      </template>

      <template #leaf-back>
        <BookPageContent
          side="left"
          :spread="leafBackSpread.spread"
          :is-cover="leafBackSpread.isCover"
          :is-static="true"
          :races="leafBackSpread.leftRaces"
          :total-count="filteredRaces.length"
          :featured-race="featuredRace"
          :cover-season-label="coverSeasonLabel"
          :region-chips="regionChips"
          :selected-region="selectedRegion"
          :has-pagination="hasPagination"
          :format-month-day="formatMonthDay"
          :extract-region="extractRegion"
        />
      </template>
    </BookPageTurn>
  </div>
</template>

<style scoped>
.home-atlas-book {
  position: relative;
}
</style>
