<script setup>
import { RouterLink } from 'vue-router'
import BookPagination from './BookPagination.vue'
import CoastIllustration from './CoastIllustration.vue'

const props = defineProps({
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
  regionChips: {
    type: Array,
    default: () => [],
  },
  selectedRegion: {
    type: String,
    default: '전체',
  },
  loading: {
    type: Boolean,
    default: false,
  },
  errorMessage: {
    type: String,
    default: '',
  },
  currentPage: {
    type: Number,
    default: 1,
  },
  totalPages: {
    type: Number,
    default: 1,
  },
  hasPagination: {
    type: Boolean,
    default: false,
  },
  isTurning: {
    type: Boolean,
    default: false,
  },
  formatMonthDay: {
    type: Function,
    required: true,
  },
  extractRegion: {
    type: Function,
    required: true,
  },
})

const emit = defineEmits(['select-region', 'retry', 'change-page', 'hover-next'])

const showFilters = () =>
  (props.side === 'right' && props.spread === 1) || (props.side === 'left' && props.spread > 1)
</script>

<template>
  <!-- Left Burgundy Hardcover (Spread 1 only) -->
  <section v-if="isCover" class="binding home-binding">
    <div class="frame">
      <small>{{ coverSeasonLabel }}</small>
      <div>
        <h1>RUNCHELIN</h1>
        <strong>달리는 여행자를 위한 안내서</strong>
      </div>
      <component
        :is="isStatic ? 'div' : RouterLink"
        :to="isStatic ? undefined : featuredRace ? `/marathons/${featuredRace.marathonId}` : '/ai-chat'"
        class="illustration"
        :aria-label="featuredRace ? `${featuredRace.name} 보기` : 'AI 대회 추천 보기'"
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

  <!-- Ivory Paper Index Page (Left or Right) -->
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
    <div
      class="book-page-edges"
      :class="side === 'left' ? 'edges-left' : 'edges-right'"
      aria-hidden="true"
    />

    <div class="home-index-header">
      <div class="bar">
        <template v-if="showFilters()">
          <b>지역별 대회 색인</b>
          <span>{{ totalCount.toLocaleString('ko-KR') }}개 대회</span>
        </template>
        <template v-else>
          <b>RUNCHELIN · 대회 색인</b>
          <span>{{ rangeLabel }}</span>
        </template>
      </div>

      <!-- Filter area (structured for future search & filter expansion) -->
      <div
        v-if="showFilters() && regionChips.length > 1"
        class="chips home-chips"
        role="group"
        aria-label="지역 필터"
      >
        <button
          v-for="region in regionChips"
          :key="region"
          type="button"
          :class="{ selected: selectedRegion === region }"
          :tabindex="isStatic ? -1 : undefined"
          @click="!isStatic && emit('select-region', region)"
        >
          {{ region }}
        </button>
      </div>

      <div v-if="showFilters()" class="home-heading-row">
        <h2>어디로 달려볼까요?</h2>
        <button
          v-if="side === 'left' && spread > 1 && !isStatic"
          type="button"
          class="cover-back-btn"
          @click="emit('change-page', 1)"
        >
          ← 표지로
        </button>
      </div>
      <div v-else class="home-sub-heading">
        <span class="sub-kicker">INDEX CONTINUATION</span>
        <span class="sub-region">{{ selectedRegion }} 지역</span>
      </div>
    </div>

    <div v-if="loading && side === 'right'" class="state-box">대회 색인을 펼치고 있습니다.</div>
    <div v-else-if="errorMessage && side === 'right'" class="state-box">
      <p>{{ errorMessage }}</p>
      <button v-if="!isStatic" type="button" class="btn" @click="emit('retry')">다시 시도</button>
    </div>
    <div v-else-if="totalCount === 0 && side === 'right'" class="state-box">
      등록된 대회가 없습니다.
    </div>
    <div v-else class="home-destinations">
      <div
        v-if="races.length > 0"
        class="book-race-list"
        :class="{ 'is-paginated': hasPagination }"
      >
        <component
          :is="isStatic ? 'div' : RouterLink"
          v-for="race in races"
          :key="race.marathonId"
          class="line book-race-line"
          :to="isStatic ? undefined : `/marathons/${race.marathonId}`"
        >
          <span class="date book-race-date">{{ formatMonthDay(race.eventDate) }}</span>
          <div class="book-race-info">
            <strong :title="race.name">{{ race.name }}</strong>
            <small>{{ extractRegion(race.location) || race.location || '지역 미정' }}</small>
          </div>
          <span class="book-race-arrow" aria-hidden="true">↗</span>
        </component>
      </div>
      <div
        v-else
        class="book-race-list book-end-sheet"
        :class="{ 'is-paginated': hasPagination }"
      >
        <div class="end-sheet-inner">
          <span class="end-sheet-fleuron" aria-hidden="true">❦</span>
          <strong>이 색인의 마지막 장입니다</strong>
          <p>원하는 대회를 찾지 못하셨다면 AI 가이드에게 추천받아 보세요.</p>
        </div>
      </div>

      <div v-if="side === 'right' && hasPagination" class="home-pagination-wrap">
        <BookPagination
          :current-page="currentPage"
          :total-pages="totalPages"
          :disabled="isTurning || isStatic"
          @change="!isStatic && emit('change-page', $event)"
          @hover-next="!isStatic && emit('hover-next', $event)"
        />
      </div>
    </div>

    <div v-if="side === 'right'" class="home-index-footer">
      <component
        :is="isStatic ? 'span' : RouterLink"
        :to="isStatic ? undefined : '/ai-chat'"
        class="btn primary"
      >
        AI 가이드에게 추천받기 ↗
      </component>
      <div class="row">
        <component :is="isStatic ? 'span' : RouterLink" :to="isStatic ? undefined : '/community'">
          러너 여행기 →
        </component>
        <component
          :is="isStatic ? 'span' : RouterLink"
          :to="isStatic ? undefined : '/community/write'"
        >
          여행기 쓰기 →
        </component>
      </div>
    </div>

    <div v-else class="home-left-footer">
      <span class="left-folio-note">RUNCHELIN · {{ selectedRegion }} 색인</span>
      <span class="left-folio-page">{{ (spread - 1) * 2 }}쪽</span>
    </div>
  </section>
</template>

<style scoped>
.home-binding {
  height: 100%;
  position: relative;
}

.cover-race-link {
  display: inline-block;
}

.home-index-page {
  position: relative;
  height: 100%;
  display: flex;
  flex-direction: column;
  padding: 20px 6.5% 18px;
  background: var(--paper);
}

.is-right-page {
  background: linear-gradient(
    90deg,
    rgba(71, 49, 21, 0.14) 0%,
    rgba(71, 49, 21, 0.03) 4%,
    var(--paper) 9%
  );
  box-shadow:
    inset -1px 0 0 rgba(182, 162, 128, 0.55),
    inset -10px 0 18px -12px rgba(71, 49, 21, 0.16);
}

.is-left-page {
  background: linear-gradient(
    270deg,
    rgba(71, 49, 21, 0.14) 0%,
    rgba(71, 49, 21, 0.03) 4%,
    var(--paper) 9%
  );
  box-shadow:
    inset 1px 0 0 rgba(182, 162, 128, 0.55),
    inset 10px 0 18px -12px rgba(71, 49, 21, 0.14);
  border-right: 1px solid rgba(182, 162, 128, 0.55);
}

/* Central spine gutter shading */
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

/* Subtle burgundy silk ribbon bookmark at the top edge */
.book-top-ribbon {
  position: absolute;
  top: 0;
  right: 32px;
  width: 15px;
  height: 30px;
  background: linear-gradient(180deg, #742018 0%, var(--red) 55%, #a13428 100%);
  clip-path: polygon(0 0, 100% 0, 100% 100%, 50% 76%, 0 100%);
  box-shadow: 0 3px 6px rgba(56, 20, 14, 0.25);
  pointer-events: none;
  z-index: 4;
  opacity: 0.9;
}

/* Stacked paper layers along outer edges */
.book-page-edges {
  position: absolute;
  top: 6px;
  bottom: 6px;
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

.edges-right {
  right: -7px;
  border-right: 1px solid #b5a07a;
  border-radius: 0 2px 2px 0;
  box-shadow: 3px 4px 10px rgba(64, 41, 17, 0.16);
}

.edges-left {
  left: -7px;
  border-left: 1px solid #b5a07a;
  border-radius: 2px 0 0 2px;
  box-shadow: -3px 4px 10px rgba(64, 41, 17, 0.16);
}

.home-index-header {
  position: relative;
  z-index: 2;
}

.home-heading-row {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 10px;
  margin: 4px 0 8px;
}

.home-index-page .home-heading-row h2 {
  font-size: 22px;
  margin: 0;
}

.cover-back-btn {
  font-family: var(--serif);
  font-size: 12.5px;
  font-weight: 700;
  color: var(--red);
  border-bottom: 1px solid rgba(146, 46, 36, 0.35);
  padding-bottom: 1px;
  white-space: nowrap;
}

.cover-back-btn:hover {
  border-bottom-color: var(--red);
}

.home-sub-heading {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin: 10px 0 10px;
  padding-bottom: 4px;
}

.sub-kicker {
  font: italic 13px Georgia, serif;
  letter-spacing: 0.1em;
  color: #8a785c;
}

.sub-region {
  font-family: var(--serif);
  font-size: 12.5px;
  font-weight: 700;
  color: var(--pine);
}

.home-index-page .home-chips {
  gap: 5px;
  margin: 8px 0 6px;
}

.home-index-page .home-chips button {
  padding: 3px 9px;
  font-size: 12px;
}

.home-destinations {
  position: relative;
  z-index: 2;
  flex: 1;
  display: flex;
  flex-direction: column;
}

.home-pagination-wrap {
  margin-top: auto;
}

.book-race-list {
  border-top: 1px solid var(--line);
}

/* Fixed 5-row height so book height & pagination stay rock-solid across spreads */
.home-index-page .book-race-list.is-paginated {
  min-height: 255px;
}

.home-index-page .line.book-race-line {
  padding: 7px 4px;
  gap: 12px;
  min-height: 51px;
  transition:
    background-color 0.16s ease,
    padding-left 0.16s ease;
}

.home-index-page a.line.book-race-line:hover {
  background: rgba(146, 46, 36, 0.045);
  padding-left: 8px;
}

.home-index-page .book-race-date {
  font-size: 18px;
  min-width: 48px;
}

.book-race-info {
  flex: 1;
  min-width: 0;
}

.book-race-info strong {
  display: block;
  font-size: 14.5px;
  line-height: 1.3;
  font-family: var(--serif);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.book-race-info small {
  display: block;
  font-size: 11.5px;
  line-height: 1.3;
  margin-top: 1px;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.book-race-arrow {
  font-size: 14px;
  color: #8a7c64;
  flex: none;
  transition:
    transform 0.18s ease,
    color 0.18s ease;
}

a.book-race-line:hover .book-race-arrow {
  color: var(--red);
  transform: translate(2px, -2px);
}

/* Graceful empty right page on odd final spread */
.book-end-sheet {
  display: flex;
  align-items: center;
  justify-content: center;
  border-bottom: 1px solid var(--line);
  text-align: center;
  padding: 28px 18px;
}

.end-sheet-inner {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 8px;
  max-width: 260px;
}

.end-sheet-fleuron {
  font-family: Georgia, var(--serif);
  font-size: 20px;
  color: var(--red);
  opacity: 0.72;
}

.end-sheet-inner strong {
  font-family: var(--serif);
  font-size: 15px;
  color: #4a4134;
}

.end-sheet-inner p {
  font-size: 13px;
  line-height: 1.6;
  color: var(--muted);
}

.home-index-footer {
  position: relative;
  z-index: 2;
  margin-top: 10px;
  padding-top: 4px;
}

.home-index-page .home-index-footer .btn {
  display: block;
  text-align: center;
  margin-top: 0;
  padding: 9px 14px;
}

.home-index-page .home-index-footer .row {
  margin-top: 10px;
  font-weight: bold;
  font-size: 13.5px;
}

.home-left-footer {
  position: relative;
  z-index: 2;
  margin-top: auto;
  padding-top: 18px;
  border-top: 1px solid rgba(203, 187, 155, 0.65);
  display: flex;
  align-items: center;
  justify-content: space-between;
  font-family: Georgia, var(--serif);
  font-size: 12px;
  color: #847762;
}

.left-folio-page {
  color: var(--red);
  font-weight: 700;
}

@media (max-width: 790px) {
  .home-index-page {
    padding: 22px 5.5% 20px;
    background: var(--paper);
    box-shadow: none;
    border-right: 0;
  }

  .is-left-page {
    border-bottom: 1px dashed var(--line);
  }

  .book-spine-shadow,
  .book-page-edges {
    display: none;
  }

  .book-top-ribbon {
    right: 20px;
    width: 13px;
    height: 24px;
  }

  .home-heading-row h2 {
    font-size: 22px;
  }

  .book-race-list.is-paginated {
    min-height: 0;
  }

  .book-race-line {
    padding: 9px 2px;
    min-height: 54px;
    gap: 10px;
  }

  .book-race-date {
    font-size: 17px;
    min-width: 46px;
  }

  .book-race-info strong {
    font-size: 14.5px;
  }
}
</style>
