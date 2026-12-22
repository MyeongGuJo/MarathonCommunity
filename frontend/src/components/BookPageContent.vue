<script setup>
import { RouterLink } from 'vue-router'
import QuickCalendar from './QuickCalendar.vue'
import CoastIllustration from './CoastIllustration.vue'

const COURSE_ORDER = ['FULL', 'HALF', '10K', '5K', 'ETC']
const COURSE_DISPLAY = {
  FULL: 'FULL',
  HALF: 'HALF',
  '10K': '10K',
  '5K': '5K',
  ETC: '기타',
}

defineProps({
  side: {
    type: String,
    required: true, // 'left' | 'right'
  },
  spread: {
    type: Number,
    required: true,
  },
  isCover: {
    type: Boolean,
    default: false,
  },
  isStatic: {
    type: Boolean,
    default: false,
  },
  races: {
    type: Array,
    default: () => [],
  },
  totalCount: {
    type: Number,
    default: 0,
  },
  totalRawCount: {
    type: Number,
    default: 0,
  },
  rangeLabel: {
    type: String,
    default: '',
  },
  featuredRace: {
    type: Object,
    default: null,
  },
  coverSeasonLabel: {
    type: String,
    default: '',
  },
  loading: {
    type: Boolean,
    default: false,
  },
  errorMessage: {
    type: String,
    default: '',
  },
  extractRegion: {
    type: Function,
    required: true,
  },
})

const emit = defineEmits(['reset-filters', 'retry'])

function splitDateParts(eventDate) {
  if (!eventDate || typeof eventDate !== 'string') {
    return { month: '--', day: '--' }
  }
  const match = eventDate.match(/^\d{4}-(\d{2})-(\d{2})/)
  if (!match) return { month: '--', day: eventDate }
  return { month: match[1], day: match[2] }
}

function formatCourseLabels(courseTypes) {
  if (!Array.isArray(courseTypes) || courseTypes.length === 0) return []
  const normalized = new Set(
    courseTypes
      .map((c) => (typeof c === 'string' ? c.trim().toUpperCase() : ''))
      .filter(Boolean),
  )
  const ordered = []
  for (const code of COURSE_ORDER) {
    if (normalized.has(code)) {
      ordered.push(COURSE_DISPLAY[code])
      normalized.delete(code)
    }
  }
  for (const extra of normalized) {
    ordered.push(COURSE_DISPLAY[extra] || extra)
  }
  return ordered
}
</script>

<template>
  <!-- Left Burgundy Hardcover (Spread 1 only) -->
  <section v-if="isCover" class="binding home-binding">
    <div class="frame home-cover-frame">
      <small>{{ coverSeasonLabel }}</small>
      <div>
        <h1>RUNCHELIN</h1>
        <strong>달리는 여행자를 위한 안내서</strong>
      </div>
      <component
        :is="isStatic ? 'div' : RouterLink"
        :to="isStatic ? undefined : featuredRace ? `/marathons/${featuredRace.marathonId}` : '/ai-chat'"
        class="illustration cover-illustration"
        :aria-label="featuredRace ? `${featuredRace.name} 보기` : '런슐랭 가이드 보기'"
      >
        <CoastIllustration />
      </component>
      <component
        :is="isStatic ? 'span' : RouterLink"
        v-if="featuredRace"
        :to="isStatic ? undefined : `/marathons/${featuredRace.marathonId}`"
        class="cover-race-link"
      >
        {{ featuredRace.name }} &nbsp; ↗
      </component>
      <component
        :is="isStatic ? 'span' : RouterLink"
        v-else
        :to="isStatic ? undefined : '/ai-chat'"
        class="cover-race-link"
      >
        AI 가이드에게 대회 추천받기 &nbsp; ↗
      </component>
    </div>
  </section>

  <!-- Symmetrical Ivory Index Page (Left or Right) -->
  <section
    v-else
    class="index-page home-index-page"
    :class="[side === 'left' ? 'is-left-page' : 'is-right-page']"
  >
    <div
      class="book-spine-shadow"
      :class="side === 'left' ? 'spine-right' : 'spine-left'"
      aria-hidden="true"
    />
    <div v-if="side === 'right'" class="book-top-ribbon" aria-hidden="true" />

    <!-- Identical Header Height on Both Pages -->
    <header class="page-head">
      <div class="page-title-group">
        <h2 class="page-title">마라톤 대회 색인</h2>
        <span class="page-count">({{ totalCount.toLocaleString('ko-KR') }})</span>
      </div>
      <span class="page-range">{{ rangeLabel }}</span>
    </header>

    <!-- Page Body -->
    <div v-if="loading && side === 'right'" class="page-state-box">
      대회 색인을 펼치고 있습니다.
    </div>
    <div v-else-if="errorMessage && side === 'right'" class="page-state-box">
      <p>{{ errorMessage }}</p>
      <button v-if="!isStatic" type="button" class="btn state-btn" @click="emit('retry')">
        다시 시도
      </button>
    </div>
    <div v-else-if="totalRawCount === 0 && side === 'right'" class="page-state-box">
      등록된 대회가 없습니다.
    </div>
    <div v-else-if="totalCount === 0 && side === 'right'" class="page-state-box">
      <p>검색 조건에 맞는 대회가 없습니다.</p>
      <button
        v-if="!isStatic"
        type="button"
        class="btn state-btn"
        @click="emit('reset-filters')"
      >
        필터 초기화
      </button>
    </div>
    <div v-else-if="races.length > 0" class="race-grid-5">
      <div v-for="race in races" :key="race.marathonId" class="race-row">
        <component
          :is="isStatic ? 'div' : RouterLink"
          class="race-slot"
          :to="isStatic ? undefined : `/marathons/${race.marathonId}`"
        >
          <div class="slot-date" aria-hidden="true">
            <span class="slot-month">{{ splitDateParts(race.eventDate).month }}</span>
            <span class="slot-day">{{ splitDateParts(race.eventDate).day }}</span>
          </div>

          <div class="slot-divider" aria-hidden="true" />

          <div class="slot-info">
            <strong class="slot-name" :title="race.name">{{ race.name }}</strong>
            <small class="slot-meta">
              <span v-if="race.badge" class="slot-status" :class="race.badge.key">{{ race.badge.label }}</span>
              <span class="meta-region">{{ extractRegion(race.location) || race.location || '지역 미정' }}</span>
              <template v-if="formatCourseLabels(race.courseTypes).length > 0">
                <span class="meta-dot" aria-hidden="true">·</span>
                <span class="meta-courses">
                  <span
                    v-for="course in formatCourseLabels(race.courseTypes)"
                    :key="course"
                    class="meta-course-item"
                  >{{ course }}</span>
                </span>
              </template>
            </small>
          </div>

          <span class="slot-arrow" aria-hidden="true">↗</span>
        </component>
        <QuickCalendar v-if="!isStatic" :id="race.marathonId" :name="race.name" />
      </div>
    </div>
    <div v-else class="page-end-sheet">
      <span class="end-fleuron" aria-hidden="true">❦</span>
      <strong>이 색인의 마지막 장입니다</strong>
      <p>하단 AI 가이드에게 원하는 조건의 대회를 추천받아 보세요.</p>
    </div>
  </section>
</template>

<style scoped>
/* Fixed-height cover that never stretches across page transitions */
.home-binding {
  height: 100%;
  position: relative;
  overflow: hidden;
}

.cover-race-link {
  display: inline-block;
  max-width: 100%;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

/* Symmetrical Inner Page */
.home-index-page {
  position: relative;
  height: 100%;
  display: flex;
  flex-direction: column;
  padding: 28px 34px 54px;
  background: var(--paper);
}

.is-right-page {
  background: linear-gradient(
    90deg,
    rgba(71, 49, 21, 0.14) 0%,
    rgba(71, 49, 21, 0.03) 4%,
    var(--paper) 9%
  );
  box-shadow: inset -10px 0 18px -12px rgba(71, 49, 21, 0.14);
}

.is-left-page {
  background: linear-gradient(
    270deg,
    rgba(71, 49, 21, 0.14) 0%,
    rgba(71, 49, 21, 0.03) 4%,
    var(--paper) 9%
  );
  box-shadow: inset 10px 0 18px -12px rgba(71, 49, 21, 0.12);
  border-right: 1px solid rgba(182, 162, 128, 0.55);
}

/* Central Spine Shadow */
.book-spine-shadow {
  position: absolute;
  top: 0;
  bottom: 0;
  width: 26px;
  pointer-events: none;
  z-index: 3;
}

.spine-left {
  left: 0;
  background: linear-gradient(
    90deg,
    rgba(56, 32, 14, 0.28) 0%,
    rgba(56, 32, 14, 0.12) 26%,
    rgba(56, 32, 14, 0.03) 65%,
    transparent 100%
  );
}

.spine-right {
  right: 0;
  background: linear-gradient(
    270deg,
    rgba(56, 32, 14, 0.26) 0%,
    rgba(56, 32, 14, 0.1) 26%,
    rgba(56, 32, 14, 0.02) 65%,
    transparent 100%
  );
}

/* Top-right Burgundy Silk Ribbon */
.book-top-ribbon {
  position: absolute;
  top: 0;
  right: 32px;
  width: 15px;
  height: 28px;
  background: linear-gradient(180deg, #742018 0%, var(--red) 55%, #a13428 100%);
  clip-path: polygon(0 0, 100% 0, 100% 100%, 50% 76%, 0 100%);
  box-shadow: 0 3px 6px rgba(56, 20, 14, 0.25);
  pointer-events: none;
  z-index: 4;
  opacity: 0.9;
}

/* Identical Header on Left & Right Pages */
.page-head {
  position: relative;
  z-index: 2;
  height: 40px;
  flex: none;
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 12px;
  padding-bottom: 10px;
  border-bottom: 2px solid var(--red);
}

.page-title-group {
  display: inline-flex;
  align-items: baseline;
  gap: 5px;
  min-width: 0;
}

.home-index-page .page-title {
  margin: 0;
  font-family: var(--serif);
  font-size: 16px;
  font-weight: 800;
  letter-spacing: -0.03em;
  color: var(--ink);
}

.page-count {
  font-family: Georgia, var(--serif);
  font-size: 13px;
  font-weight: 600;
  color: #7c6f5a;
  white-space: nowrap;
}

.page-range {
  font: italic 13.5px Georgia, var(--serif);
  color: #6b5e4a;
  white-space: nowrap;
}

/* Fixed 5-Slot Equal Grid — guarantees identical start, row height, and end alignment */
.race-grid-5 {
  position: relative;
  z-index: 2;
  flex: 1;
  min-height: 0;
  display: grid;
  grid-template-rows: repeat(5, minmax(0, 1fr));
}

.race-row { display: flex; min-width: 0; border-bottom: 1px solid var(--line); }
.race-slot {
  flex: 1;
  display: flex;
  align-items: center;
  gap: 16px;
  padding: 0 6px;
  min-width: 0;
  transition:
    background-color 0.16s ease,
    padding-left 0.16s ease;
}

a.race-slot:hover {
  background: rgba(146, 46, 36, 0.045);
  padding-left: 10px;
}

.slot-date {
  width: 38px;
  flex: none;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  line-height: 1;
  color: var(--red);
  font-family: Georgia, serif;
}

.slot-month {
  font-size: 11px;
  font-weight: 700;
  letter-spacing: 0.04em;
  opacity: 0.85;
  margin-bottom: 2px;
}

.slot-day {
  font-size: 23px;
  font-weight: 700;
  letter-spacing: -0.05em;
}

.slot-divider {
  width: 1px;
  height: 32px;
  background: #cfc0a2;
  flex: none;
}

.slot-info {
  flex: 1;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 3px;
}

.slot-name {
  display: block;
  font-family: var(--serif);
  font-size: 15.5px;
  font-weight: 700;
  line-height: 1.28;
  color: var(--ink);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.slot-status {
  flex: none;
  font-size: 11px;
  font-weight: 700;
  color: var(--muted, #705d46);
  border-right: 1px solid #b8a686;
  padding-right: 6px;
}
.slot-status.open, .slot-status.race { color: #285447; }
.slot-status.urgent, .slot-status.cancelled { color: var(--red); }
.slot-status.upcoming { color: #795114; }

.slot-meta {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 12px;
  line-height: 1.3;
  min-width: 0;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.meta-region {
  color: var(--muted);
  flex: none;
}

.meta-dot {
  color: #a9987b;
  flex: none;
}

.meta-courses {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  font-family: Georgia, var(--serif);
  font-size: 11px;
  letter-spacing: 0.03em;
  color: #6b5d47;
  overflow: hidden;
}

.meta-course-item {
  flex: none;
}

.slot-arrow {
  font-size: 15px;
  color: #8a7c64;
  flex: none;
  transition:
    transform 0.18s ease,
    color 0.18s ease;
}

a.race-slot:hover .slot-arrow {
  color: var(--red);
  transform: translate(2px, -2px);
}

/* Empty / Loading / Error / End-sheet states fill body without changing book height */
.page-state-box,
.page-end-sheet {
  position: relative;
  z-index: 2;
  flex: 1;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  text-align: center;
  gap: 10px;
  padding: 24px 16px;
  color: var(--muted);
}

.state-btn {
  display: inline-block;
  margin-top: 4px;
  padding: 8px 16px;
  font-size: 13px;
}

.end-fleuron {
  font-family: Georgia, var(--serif);
  font-size: 22px;
  color: var(--red);
  opacity: 0.72;
}

.page-end-sheet strong {
  font-family: var(--serif);
  font-size: 15.5px;
  color: #4a4134;
}

.page-end-sheet p {
  font-size: 13px;
  line-height: 1.6;
  max-width: 260px;
}

@media (max-width: 790px) {
  .home-binding {
    min-height: 400px;
  }

  .home-index-page {
    padding: 22px 20px 52px;
    background: var(--paper);
    box-shadow: none;
    border-right: 0;
  }

  .is-left-page {
    border-bottom: 1px dashed var(--line);
  }

  .book-spine-shadow {
    display: none;
  }

  .book-top-ribbon {
    right: 18px;
    width: 13px;
    height: 24px;
  }

  .race-grid-5 {
    grid-template-rows: none;
    grid-auto-rows: 78px;
  }

  .slot-name {
    font-size: 15px;
  }

  .slot-day {
    font-size: 22px;
  }
}
</style>
