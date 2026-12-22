<script setup>
import { accepting, isUpcoming, statusDisplay, useTodayKst } from '../services/raceStatus'
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { RouterLink } from 'vue-router'
import BookPageContent from '../components/BookPageContent.vue'
import BookPageTurn from '../components/BookPageTurn.vue'
import BookPagination from '../components/BookPagination.vue'
import BookSearchFilters from '../components/BookSearchFilters.vue'
import { marathonOptionsRequest } from '../services/api'

const FIRST_SPREAD_RIGHT_COUNT = 5
const SPREAD_LEFT_COUNT = 5
const SPREAD_RIGHT_COUNT = 5
const RACES_PER_SPREAD = SPREAD_LEFT_COUNT + SPREAD_RIGHT_COUNT
const PAGE_TURN_DURATION_MS = 680

// Fixed 17 provinces always shown in dropdown regardless of current dataset
const FIXED_REGIONS = [
  '서울',
  '경기',
  '인천',
  '강원',
  '충북',
  '충남',
  '대전',
  '세종',
  '전북',
  '전남',
  '광주',
  '경북',
  '경남',
  '대구',
  '울산',
  '부산',
  '제주',
]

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

// Search, filter & sort state (managed outside book turn animation)
const searchQuery = ref('')
const selectedRegion = ref('전체')
const selectedYearMonth = ref('전체')
const selectedCourses = ref([])
const selectedSchedule = ref('upcoming')
const sortBy = ref('date-asc')

// Pagination & page turn state
const currentPage = ref(1)
const isTurning = ref(false)
const turnDirection = ref('next')
const turnFromPage = ref(1)
const turnToPage = ref(1)
const peelNextHint = ref(false)
const peelPrevHint = ref(false)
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

function normalizeSearchText(text) {
  return String(text || '')
    .replace(/\s+/g, '')
    .toLowerCase()
}

function extractYear(eventDate) {
  if (!eventDate || typeof eventDate !== 'string') return ''
  const match = eventDate.match(/^(\d{4})/)
  return match ? match[1] : ''
}

function extractYearMonth(eventDate) {
  if (!eventDate || typeof eventDate !== 'string') return ''
  const match = eventDate.match(/^(\d{4}-\d{2})/)
  return match ? match[1] : ''
}

const kst = useTodayKst()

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
  const today = kst.value
  const upcoming = races.value
    .filter((race) => isUpcoming(race, today))
    .sort((a, b) => a.eventDate.localeCompare(b.eventDate))
  return upcoming[0] || null
})

const coverSeasonLabel = computed(() => {
  const year = extractYear(featuredRace.value?.eventDate) || kst.value.slice(0, 4)
  return `KOREA · ${year}`
})

// Dynamic year-month options from DB event dates (no hardcoded years)
const yearMonthOptions = computed(() => {
  const ymSet = new Set()
  for (const race of races.value) {
    const ym = extractYearMonth(race.eventDate)
    if (ym) ymSet.add(ym)
  }
  return [...ymSet].sort().map((ym) => {
    const [year, month] = ym.split('-')
    return {
      value: ym,
      label: `${year}년 ${Number(month)}월`,
    }
  })
})

// Full data pipeline:
// races -> name search -> region -> year-month -> distance (OR) -> schedule (KST) -> immutable sort
const racesWithStatus = computed(() => races.value.map((race) => ({
  ...race, badge: statusDisplay(race.status),
})))

const filteredAndSortedRaces = computed(() => {
  const query = normalizeSearchText(searchQuery.value)
  const region = selectedRegion.value
  const yearMonth = selectedYearMonth.value
  const courses = selectedCourses.value
  const schedule = selectedSchedule.value
  const todayKst = kst.value

  const filtered = racesWithStatus.value.filter((race) => {
    if (query && !normalizeSearchText(race.name).includes(query)) return false

    if (region !== '전체' && extractRegion(race.location) !== region) return false

    if (yearMonth !== '전체' && extractYearMonth(race.eventDate) !== yearMonth) return false

    if (courses.length > 0) {
      const raceCourses = Array.isArray(race.courseTypes)
        ? race.courseTypes.map((c) => String(c || '').trim().toUpperCase())
        : []
      if (raceCourses.length === 0) return false
      if (!courses.some((selected) => raceCourses.includes(selected))) return false
    }

    const { key } = race.badge
    if (schedule === 'upcoming') return isUpcoming(race, todayKst)
    if (schedule === 'past') return key === 'ended'
    if (schedule === 'waiting') return key === 'upcoming'
    if (schedule === 'open') return accepting(key)
    return true
  })

  return [...filtered].sort((a, b) => {
    if (sortBy.value === 'rating') {
      const diff = (b.previousYearRating ?? 0) - (a.previousYearRating ?? 0)
      if (diff) return diff
    }
    if (sortBy.value === 'deadline') {
      const deadline = (race) => (accepting(race.badge.key) && race.regEndDate) || '9999-12-31'
      const diff = deadline(a).localeCompare(deadline(b))
      if (diff) return diff
    }
    const dateA =
      typeof a.eventDate === 'string' && /^\d{4}-\d{2}-\d{2}/.test(a.eventDate)
        ? a.eventDate.slice(0, 10)
        : ''
    const dateB =
      typeof b.eventDate === 'string' && /^\d{4}-\d{2}-\d{2}/.test(b.eventDate)
        ? b.eventDate.slice(0, 10)
        : ''

    if (sortBy.value === 'name-asc') {
      return (a.name || '').localeCompare(b.name || '', 'ko') || dateA.localeCompare(dateB)
    }

    if (!dateA && !dateB) return (a.name || '').localeCompare(b.name || '', 'ko')
    if (!dateA) return 1
    if (!dateB) return -1

    const diff = sortBy.value === 'date-desc' ? dateB.localeCompare(dateA) : dateA.localeCompare(dateB)
    return diff !== 0 ? diff : (a.name || '').localeCompare(b.name || '', 'ko')
  })
})

// Spread 1: Cover | 1~5 (5 races)
// Spread 2+: Left 5 races | Right 5 races (10 races per spread)
const totalPages = computed(() => {
  const count = filteredAndSortedRaces.value.length
  if (count <= FIRST_SPREAD_RIGHT_COUNT) return 1
  return 1 + Math.ceil((count - FIRST_SPREAD_RIGHT_COUNT) / RACES_PER_SPREAD)
})

const hasPagination = computed(() => filteredAndSortedRaces.value.length > FIRST_SPREAD_RIGHT_COUNT)

function formatRange(startIndex, count) {
  if (count <= 0) return '마지막 장'
  const from = startIndex + 1
  const to = startIndex + count
  return from === to ? `No. ${from}` : `No. ${from} – ${to}`
}

function getSpreadData(spread) {
  const safeSpread = Math.min(Math.max(1, spread), totalPages.value)
  if (safeSpread === 1) {
    const rightRaces = filteredAndSortedRaces.value.slice(0, FIRST_SPREAD_RIGHT_COUNT)
    return {
      spread: 1,
      isCover: true,
      leftRaces: [],
      rightRaces,
      leftRangeLabel: '',
      rightRangeLabel: rightRaces.length ? formatRange(0, rightRaces.length) : '0개 대회',
    }
  }

  const leftStart = FIRST_SPREAD_RIGHT_COUNT + (safeSpread - 2) * RACES_PER_SPREAD
  const rightStart = leftStart + SPREAD_LEFT_COUNT
  const leftRaces = filteredAndSortedRaces.value.slice(leftStart, leftStart + SPREAD_LEFT_COUNT)
  const rightRaces = filteredAndSortedRaces.value.slice(rightStart, rightStart + SPREAD_RIGHT_COUNT)

  return {
    spread: safeSpread,
    isCover: false,
    leftRaces,
    rightRaces,
    leftRangeLabel: formatRange(leftStart, leftRaces.length),
    rightRangeLabel: formatRange(rightStart, rightRaces.length),
  }
}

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

function resetToFirstPageImmediately() {
  clearTurnTimer()
  isTurning.value = false
  peelNextHint.value = false
  peelPrevHint.value = false
  currentPage.value = 1
  turnFromPage.value = 1
  turnToPage.value = 1
}

function updateSearchQuery(value) {
  searchQuery.value = value
  resetToFirstPageImmediately()
}

function updateRegion(value) {
  selectedRegion.value = value
  resetToFirstPageImmediately()
}

function updateYearMonth(value) {
  selectedYearMonth.value = value
  resetToFirstPageImmediately()
}

function updateCourses(value) {
  selectedCourses.value = Array.isArray(value) ? value : []
  resetToFirstPageImmediately()
}

function updateSchedule(value) {
  selectedSchedule.value = value
  resetToFirstPageImmediately()
}

function updateSortBy(value) {
  sortBy.value = value
  resetToFirstPageImmediately()
}

function resetAllFilters() {
  searchQuery.value = ''
  selectedRegion.value = '전체'
  selectedYearMonth.value = '전체'
  selectedCourses.value = []
  selectedSchedule.value = 'upcoming'
  sortBy.value = 'date-asc'
  resetToFirstPageImmediately()
}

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

  peelNextHint.value = false
  peelPrevHint.value = false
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

watch(kst, () => loadRaces())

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
  <div ref="bookTopRef" class="home-atlas-workspace">
    <!-- External Top Index-Tab Search & Filters (stays fixed while pages turn) -->
    <BookSearchFilters
      :search-query="searchQuery"
      :selected-region="selectedRegion"
      :selected-year-month="selectedYearMonth"
      :selected-courses="selectedCourses"
      :selected-schedule="selectedSchedule"
      :sort-by="sortBy"
      :region-options="FIXED_REGIONS"
      :year-month-options="yearMonthOptions"
      @update:search-query="updateSearchQuery"
      @update:selected-region="updateRegion"
      @update:selected-year-month="updateYearMonth"
      @update:selected-courses="updateCourses"
      @update:selected-schedule="updateSchedule"
      @update:sort-by="updateSortBy"
      @reset="resetAllFilters"
    />

    <!-- Hardcover Book Shell -->
    <div class="home-book-shell" :class="{ 'is-turning': isTurning }">
      <div class="book-outer-edge edge-left" aria-hidden="true" />
      <div class="book-outer-edge edge-right" aria-hidden="true" />

      <BookPageTurn
        :is-turning="isTurning"
        :direction="turnDirection"
        :peel-next-hint="peelNextHint"
        :peel-prev-hint="peelPrevHint"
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
            :total-count="filteredAndSortedRaces.length"
            :total-raw-count="races.length"
            :range-label="leftBaseSpread.leftRangeLabel"
            :featured-race="featuredRace"
            :cover-season-label="coverSeasonLabel"
            :extract-region="extractRegion"
          />
        </template>

        <template #right-base>
          <BookPageContent
            side="right"
            :spread="rightBaseSpread.spread"
            :is-cover="false"
            :races="rightBaseSpread.rightRaces"
            :total-count="filteredAndSortedRaces.length"
            :total-raw-count="races.length"
            :range-label="rightBaseSpread.rightRangeLabel"
            :loading="loading"
            :error-message="errorMessage"
            :extract-region="extractRegion"
            @reset-filters="resetAllFilters"
            @retry="loadRaces"
          />
        </template>

        <template #leaf-front>
          <BookPageContent
            side="right"
            :spread="leafFrontSpread.spread"
            :is-cover="false"
            :is-static="true"
            :races="leafFrontSpread.rightRaces"
            :total-count="filteredAndSortedRaces.length"
            :total-raw-count="races.length"
            :range-label="leafFrontSpread.rightRangeLabel"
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
            :total-count="filteredAndSortedRaces.length"
            :total-raw-count="races.length"
            :range-label="leafBackSpread.leftRangeLabel"
            :featured-race="featuredRace"
            :cover-season-label="coverSeasonLabel"
            :extract-region="extractRegion"
          />
        </template>
      </BookPageTurn>
    </div>

    <!-- External Bottom Bar: Left Guide Shortcuts + Right Course Milestone Pagination -->
    <div class="home-book-bottom-bar">
      <div class="home-guide-shortcuts">
        <RouterLink to="/ai-chat" class="shortcut-primary">AI 가이드에게 추천받기 ↗</RouterLink>
        <RouterLink to="/community" class="shortcut-link">러너 여행기 →</RouterLink>
        <RouterLink to="/community/write" class="shortcut-link">여행기 쓰기 →</RouterLink>
      </div>

      <div class="home-pagination-slot">
        <BookPagination
          v-if="hasPagination"
          :current-page="currentPage"
          :total-pages="totalPages"
          :disabled="isTurning"
          @change="goToPage"
          @hover-prev="peelPrevHint = $event"
          @hover-next="peelNextHint = $event"
        />
      </div>
    </div>
  </div>
</template>

<style scoped>
.home-atlas-workspace {
  position: relative;
  max-width: 1040px;
  margin: 0 auto;
}

/* Hardcover Book Container (border connects seamlessly with top index tabs) */
.home-book-shell {
  position: relative;
  z-index: 5;
  background: var(--paper);
  border: 5px solid #74281f;
  border-radius: 3px;
  box-shadow:
    0 7px 0 #ebe0c7,
    0 9px 0 #b8a480,
    0 12px 0 #e6d8b9,
    0 14px 0 #ab9670,
    0 24px 40px #4029114a;
}

/* Elevate book above top index tabs while a page leaf is actively turning in 3D */
.home-book-shell.is-turning {
  z-index: 30;
}

.book-outer-edge {
  position: absolute;
  top: 4px;
  bottom: 4px;
  width: 7px;
  pointer-events: none;
  z-index: 0;
  background: repeating-linear-gradient(
    90deg,
    #efe3c8 0px,
    #efe3c8 1px,
    #c8b693 1px,
    #c8b693 2px
  );
  border-top: 1px solid #c8b693;
  border-bottom: 1px solid #c8b693;
}

.edge-right {
  right: -12px;
  border-right: 1px solid #b5a07a;
  border-radius: 0 2px 2px 0;
  box-shadow: 3px 4px 10px rgba(64, 41, 17, 0.16);
}

.edge-left {
  left: -12px;
  border-left: 1px solid #b5a07a;
  border-radius: 2px 0 0 2px;
  box-shadow: -3px 4px 10px rgba(64, 41, 17, 0.16);
}

/* External Bottom Bar (outside book, does not rotate with pages) */
.home-book-bottom-bar {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  margin-top: 28px;
  min-height: 44px;
}

.home-guide-shortcuts {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 14px;
}

.shortcut-primary {
  display: inline-flex;
  align-items: center;
  padding: 7px 14px;
  background: var(--red);
  color: #ffefc9;
  font-size: 13px;
  font-weight: 700;
  border: 1px solid var(--red-deep);
  transition:
    background-color 0.18s ease,
    transform 0.18s ease;
}

.shortcut-primary:hover {
  background: var(--red-deep);
  color: #fff;
  transform: translateY(-1px);
}

.shortcut-link {
  font-size: 13px;
  font-weight: 700;
  color: #4b4335;
  border-bottom: 1px solid #b8a480;
  padding-bottom: 1px;
}

.shortcut-link:hover {
  color: var(--red);
  border-bottom-color: var(--red);
}

.home-pagination-slot {
  margin-left: auto;
  display: flex;
  justify-content: flex-end;
}

@media (max-width: 790px) {
  .book-outer-edge {
    display: none;
  }

  .home-book-bottom-bar {
    flex-direction: column-reverse;
    align-items: stretch;
    gap: 14px;
    margin-top: 22px;
  }

  .home-pagination-slot {
    margin-left: 0;
    justify-content: center;
  }

  .home-guide-shortcuts {
    justify-content: center;
    gap: 10px;
  }
}
</style>
