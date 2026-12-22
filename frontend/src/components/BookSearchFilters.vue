<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'

const COURSE_OPTIONS = [
  { value: 'FULL', label: '풀코스 (42.195km)', shortLabel: '풀코스' },
  { value: 'HALF', label: '하프코스 (21.0975km)', shortLabel: '하프코스' },
  { value: '10K', label: '10km', shortLabel: '10km' },
  { value: '5K', label: '5km', shortLabel: '5km' },
  { value: 'ETC', label: '기타 종목', shortLabel: '기타' },
]

const props = defineProps({
  searchQuery: {
    type: String,
    default: '',
  },
  selectedRegion: {
    type: String,
    default: '전체',
  },
  selectedYearMonth: {
    type: String,
    default: '전체',
  },
  selectedCourses: {
    type: Array,
    default: () => [],
  },
  selectedSchedule: {
    type: String,
    default: 'upcoming',
  },
  sortBy: {
    type: String,
    default: 'date-asc',
  },
  regionOptions: {
    type: Array,
    default: () => [],
  },
  yearMonthOptions: {
    type: Array,
    default: () => [],
  },
})

const emit = defineEmits([
  'update:searchQuery',
  'update:selectedRegion',
  'update:selectedYearMonth',
  'update:selectedCourses',
  'update:selectedSchedule',
  'update:sortBy',
  'reset',
])

const courseMenuOpen = ref(false)
const courseDropdownRef = ref(null)

const isAllCourses = computed(() => props.selectedCourses.length === 0)

const courseButtonLabel = computed(() => {
  if (props.selectedCourses.length === 0) return '코스'
  if (props.selectedCourses.length === 1) {
    const found = COURSE_OPTIONS.find((opt) => opt.value === props.selectedCourses[0])
    return found ? found.shortLabel : props.selectedCourses[0]
  }
  return `코스 ${props.selectedCourses.length}개`
})

const hasActiveFilters = computed(
  () =>
    props.searchQuery.trim().length > 0 ||
    props.selectedRegion !== '전체' ||
    props.selectedYearMonth !== '전체' ||
    props.selectedCourses.length > 0 ||
    props.selectedSchedule !== 'upcoming' ||
    props.sortBy !== 'date-asc',
)

function toggleCourseMenu() {
  courseMenuOpen.value = !courseMenuOpen.value
}

function selectAllCourses() {
  emit('update:selectedCourses', [])
}

function toggleCourse(code) {
  const exists = props.selectedCourses.includes(code)
  const next = exists
    ? props.selectedCourses.filter((item) => item !== code)
    : [...props.selectedCourses, code]
  emit('update:selectedCourses', next)
}

function handleDocumentClick(event) {
  if (!courseMenuOpen.value) return
  if (courseDropdownRef.value && !courseDropdownRef.value.contains(event.target)) {
    courseMenuOpen.value = false
  }
}

function handleDocumentKeydown(event) {
  if (event.key === 'Escape' && courseMenuOpen.value) {
    courseMenuOpen.value = false
  }
}

onMounted(() => {
  document.addEventListener('click', handleDocumentClick)
  document.addEventListener('keydown', handleDocumentKeydown)
})

onBeforeUnmount(() => {
  document.removeEventListener('click', handleDocumentClick)
  document.removeEventListener('keydown', handleDocumentKeydown)
})
</script>

<template>
  <div class="index-tabs-wrapper">
    <!-- Single-row Index Tabs split cleanly at the central spine (Left: Search, Right: Filters + Sort + Reset) -->
    <div class="index-tabs-bar" role="search" aria-label="마라톤 대회 검색 및 필터">
      <div class="index-tabs-left">
        <!-- Taller, wider burgundy search tab strictly within left page -->
        <div class="index-tab index-tab-search">
          <svg
            class="search-icon"
            viewBox="0 0 20 20"
            fill="none"
            stroke="currentColor"
            stroke-width="1.7"
            aria-hidden="true"
          >
            <circle cx="9" cy="9" r="5.5" />
            <path d="M13.5 13.5L17 17" stroke-linecap="round" />
          </svg>
          <input
            type="text"
            class="search-input"
            :value="searchQuery"
            placeholder="찾고 싶은 마라톤 대회를 검색해보세요"
            aria-label="마라톤 대회명 검색"
            @input="emit('update:searchQuery', $event.target.value)"
          />
          <button
            v-if="searchQuery.length > 0"
            type="button"
            class="search-clear"
            aria-label="검색어 지우기"
            @click="emit('update:searchQuery', '')"
          >
            ×
          </button>
        </div>
      </div>

      <div class="index-tabs-right">
        <!-- Fixed 17 provinces dropdown tab -->
        <div class="index-tab index-tab-select tab-region" :class="{ 'is-active': selectedRegion !== '전체' }">
          <select
            class="tab-select"
            :value="selectedRegion"
            aria-label="지역 필터"
            @change="emit('update:selectedRegion', $event.target.value)"
          >
            <option value="전체">지역</option>
            <option v-for="region in regionOptions" :key="region" :value="region">
              {{ region }}
            </option>
          </select>
        </div>

        <!-- Dynamic year-month dropdown tab -->
        <div
          class="index-tab index-tab-select tab-month"
          :class="{ 'is-active': selectedYearMonth !== '전체' }"
        >
          <select
            class="tab-select"
            :value="selectedYearMonth"
            aria-label="개최 연월 필터"
            @change="emit('update:selectedYearMonth', $event.target.value)"
          >
            <option value="전체">월</option>
            <option v-for="ym in yearMonthOptions" :key="ym.value" :value="ym.value">
              {{ ym.label }}
            </option>
          </select>
        </div>

        <!-- Multi-select course dropdown tab -->
        <div
          ref="courseDropdownRef"
          class="index-tab index-tab-course"
          :class="{ 'is-active': !isAllCourses, 'is-open': courseMenuOpen }"
        >
          <button
            type="button"
            class="tab-select course-trigger"
            aria-haspopup="true"
            :aria-expanded="courseMenuOpen ? 'true' : 'false'"
            aria-label="참가 거리 필터"
            @click="toggleCourseMenu"
          >
            <span class="course-trigger-label">{{ courseButtonLabel }}</span>
          </button>

          <div
            v-if="courseMenuOpen"
            class="course-popover"
            role="group"
            aria-label="참가 거리 다중 선택"
          >
            <label class="course-option course-option-all">
              <input type="checkbox" :checked="isAllCourses" @change="selectAllCourses" />
              <span>전체 거리</span>
            </label>
            <div class="course-divider" />
            <label v-for="opt in COURSE_OPTIONS" :key="opt.value" class="course-option">
              <input
                type="checkbox"
                :checked="selectedCourses.includes(opt.value)"
                @change="toggleCourse(opt.value)"
              />
              <span>{{ opt.label }}</span>
            </label>
          </div>
        </div>

        <!-- Schedule filter tab -->
        <div
          class="index-tab index-tab-select tab-schedule"
          :class="{ 'is-active': selectedSchedule !== 'upcoming' }"
        >
          <select
            class="tab-select"
            :value="selectedSchedule"
            aria-label="대회 일정 필터"
            @change="emit('update:selectedSchedule', $event.target.value)"
          >
            <option value="all">전체 일정</option>
            <option value="upcoming">개최 예정</option>
            <option value="open">접수 가능한 대회</option>
            <option value="waiting">접수 예정</option>
            <option value="past">대회 종료</option>
          </select>
        </div>

        <!-- Sort dropdown tab -->
        <div class="index-tab index-tab-sort" :class="{ 'is-active': sortBy !== 'date-asc' }">
          <select
            class="tab-select"
            :value="sortBy"
            aria-label="정렬 기준"
            @change="emit('update:sortBy', $event.target.value)"
          >
            <option value="date-asc">개최일 빠른순</option>
            <option value="date-desc">개최일 늦은순</option>
            <option value="deadline">접수 마감 임박순</option>
            <option value="rating">지난해 만족도 높은순</option>
            <option value="name-asc">대회명 가나다순</option>
          </select>
        </div>

        <!-- Reset tab -->
        <button
          type="button"
          class="index-tab index-tab-reset"
          :class="{ 'has-filters': hasActiveFilters }"
          title="초기화" aria-label="검색 조건 초기화"
          @click="emit('reset')"
        >
          ↺
        </button>
      </div>
    </div>
  </div>
</template>

<style scoped>
.index-tabs-wrapper {
  position: relative;
  z-index: 20;
}

/* Single-row Index Tabs strictly bounded to Left Half (Search) & Right Half (Filters) */
.index-tabs-bar {
  display: grid;
  grid-template-columns: 1fr 1fr;
  align-items: end;
  margin-bottom: -1px;
}

.index-tabs-left {
  min-width: 0;
  display: flex;
  align-items: flex-end;
  padding: 0 14px 0 14px;
}

.index-tabs-right {
  min-width: 0;
  display: flex;
  align-items: flex-end;
  gap: 3px;
  padding: 0 14px 0 12px;
}

.index-tab {
  position: relative;
  border-radius: 10px 10px 0 0;
  border: 1.5px solid #9e8a68;
  border-bottom: 0;
  background: linear-gradient(180deg, #faf3e1 0%, var(--paper) 72%, #e8d9bc 100%);
  color: var(--ink);
  box-shadow: 0 -2px 6px rgba(64, 41, 17, 0.08);
  transition:
    background-color 0.16s ease,
    border-color 0.16s ease,
    color 0.16s ease;
}

/* Search Index Tab strictly inside left page width */
.index-tab-search {
  display: flex;
  align-items: center;
  width: 100%;
  height: 44px;
  border-color: #5e1a14;
  background: linear-gradient(180deg, #9f3226 0%, var(--red) 55%, #742018 100%);
  color: #ffefc9;
  box-shadow: 0 -3px 10px rgba(74, 24, 16, 0.22);
}

.index-tab-search:focus-within {
  border-color: #43110d;
  box-shadow: 0 -4px 12px rgba(74, 24, 16, 0.3);
}

.search-icon {
  position: absolute;
  left: 12px;
  width: 15px;
  height: 15px;
  color: #f4d39a;
  pointer-events: none;
}

.index-tab-search .search-input {
  width: 100%;
  height: 100%;
  border: 0;
  background: transparent;
  padding: 0 30px 0 34px;
  font-size: 13px;
  color: #ffefc9;
}

.index-tab-search .search-input:focus-visible {
  outline: none;
}

.index-tab-search .search-input::placeholder {
  color: rgba(255, 239, 201, 0.72);
}

.search-clear {
  position: absolute;
  right: 6px;
  width: 22px;
  height: 22px;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  font-size: 17px;
  line-height: 1;
  color: #f4d39a;
}

.search-clear:hover {
  color: #fff;
}

/* Right Page Filter & Sort Index Tabs (fit cleanly within right 50% without crossing center spine) */
.index-tab-select,
.index-tab-course,
.index-tab-sort {
  height: 38px;
  min-width: 0;
}

.tab-region {
  flex: 0.92 1 0;
}

.tab-month {
  flex: 1.05 1 0;
}

.index-tab-course {
  flex: 0.98 1 0;
}

.tab-schedule {
  flex: 0.98 1 0;
}

.index-tab-sort {
  flex: 1.24 1 0;
}

.index-tab-select:hover,
.index-tab-course:hover,
.index-tab-sort:hover,
.index-tab-course.is-open {
  border-color: var(--red);
}

.index-tab-select.is-active,
.index-tab-course.is-active,
.index-tab-sort.is-active {
  background: linear-gradient(180deg, #9f3226 0%, var(--red) 60%, #742018 100%);
  border-color: #631c15;
  color: #ffefc9;
}

.index-tab .tab-select {
  width: 100%;
  height: 100%;
  border: 0;
  background-color: transparent;
  background-image: linear-gradient(45deg, transparent 50%, currentColor 50%),
    linear-gradient(135deg, currentColor 50%, transparent 50%);
  background-position:
    calc(100% - 8px) 52%,
    calc(100% - 4px) 52%;
  background-size: 4px 4px;
  background-repeat: no-repeat;
  appearance: none;
  -webkit-appearance: none;
  padding: 0 18px 0 8px;
  font-size: 11.5px;
  font-weight: 700;
  color: inherit;
  cursor: pointer;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.index-tab .tab-select option {
  color: var(--ink);
  background: var(--paper-bright);
}

.course-trigger {
  display: flex;
  align-items: center;
  text-align: left;
}

.course-trigger-label {
  display: block;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

/* Course Multi-Select Popover */
.course-popover {
  position: absolute;
  top: calc(100% + 6px);
  left: 0;
  min-width: 186px;
  padding: 8px 10px;
  background: var(--paper-bright);
  border: 1.5px solid #9e8a68;
  box-shadow: 0 10px 22px rgba(48, 30, 12, 0.22);
  z-index: 40;
  display: flex;
  flex-direction: column;
  gap: 4px;
  color: var(--ink);
}

.course-divider {
  height: 1px;
  background: var(--line);
  margin: 2px 0;
}

.index-tabs-wrapper .course-option {
  display: flex;
  align-items: center;
  gap: 8px;
  margin: 0;
  padding: 3px 2px;
  font-size: 12.5px;
  font-weight: 500;
  color: var(--ink);
  cursor: pointer;
  white-space: nowrap;
}

.index-tabs-wrapper .course-option-all {
  font-weight: 700;
  color: var(--red);
}

.index-tabs-wrapper .course-option input[type='checkbox'] {
  width: 14px;
  height: 14px;
  padding: 0;
  margin: 0;
  accent-color: var(--red);
  flex: none;
  cursor: pointer;
}

/* Reset Tab */
.index-tab-reset {
  height: 38px;
  width: 32px;
  padding: 0;
  font-size: 18px;
  font-weight: 700;
  color: #5c5140;
  white-space: nowrap;
  flex: none;
}

.index-tab-reset:hover {
  border-color: var(--red);
  color: var(--red);
}

.index-tab-reset.has-filters {
  color: var(--red);
  border-color: rgba(146, 46, 36, 0.65);
}

@media (max-width: 960px) {
  .index-tabs-bar {
    grid-template-columns: 1fr;
    gap: 6px;
    margin-bottom: 6px;
  }

  .index-tabs-left,
  .index-tabs-right {
    padding: 0;
    flex-wrap: wrap;
    gap: 5px;
  }

  .index-tab-reset { height: 35px; }
  .index-tab {
    border-bottom: 1.5px solid #9e8a68;
    border-radius: 7px;
  }

  .index-tab-search {
    height: 40px;
    border-bottom-color: #5e1a14;
  }

  .index-tab-select,
  .index-tab-course,
  .index-tab-sort {
    height: 35px;
    flex: 1 1 auto;
    min-width: 82px;
  }

  .index-tab-select.is-active,
  .index-tab-course.is-active,
  .index-tab-sort.is-active {
    border-bottom-color: #631c15;
  }
}

@media (max-width: 600px) {
  .course-popover {
    left: auto;
    right: 0;
  }
}
</style>
