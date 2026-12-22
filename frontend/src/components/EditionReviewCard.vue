<script setup>
import { computed } from 'vue'
import { RouterLink } from 'vue-router'
import { courseNames, ratingFields } from '../services/reviewRating'
import MarathonReviewSummary from './MarathonReviewSummary.vue'

const props = defineProps({
  edition: { type: Object, required: true },
  stats: { type: Array, required: true },
  course: String,
  current: Boolean,
})
const overall = computed(() => props.stats.find(row => row.courseType === 'ALL'))
const selected = computed(() => props.stats.find(row => row.courseType === props.course) || overall.value)
</script>

<template>
  <div class="edition-card" :class="{ current }">
    <h3 v-if="!current">
      <RouterLink :to="`/marathons/${edition.marathonId}/reviews`">
        {{ edition.year }}년, 먼저 달린 사람들 · 리뷰 보기 ↗
      </RouterLink>
    </h3>
    <p v-if="!selected">{{ edition.year }}년 대회에 등록된 후기가 아직 없어요.</p>
    <template v-else>
      <p class="sample">
        {{ courseNames[selected.courseType] || '대회 전체' }} 후기 {{ selected.reviewCount }}건
        <template v-if="selected.ratingCount"> · 평가 {{ selected.ratingCount }}건 · 5점 만점</template>
      </p>
      <template v-if="selected.ratingCount">
        <div v-for="field in ratingFields" :key="field.key" class="metric">
          <span>{{ field.label }}</span>
          <span class="track" aria-hidden="true"><i :style="{ width: selected[field.key] * 20 + '%' }" /></span>
          <b>{{ Number(selected[field.key]).toFixed(1) }}</b>
        </div>
      </template>
      <p v-else>항목별 평가는 아직 없어요.</p>
      <p v-if="selected.tip" class="tip"><strong>미리 알아두기</strong> {{ selected.tip }}</p>
      <MarathonReviewSummary
        v-if="!current && overall?.reviewCount >= 4"
        :marathon-id="edition.marathonId"
        :year="edition.year"
      />
    </template>
  </div>
</template>

<style scoped>
.edition-card { margin: 20px 0; padding: 18px 0; border-block: 1px solid #bba988; font-size: 14px; overflow-wrap: anywhere; }
.edition-card.current { margin: 0; padding: 0; border: 0; }
h3 { margin: 0; font: 700 20px/1.45 var(--serif); color: var(--red); }
a { color: inherit; text-decoration: none; }
a:hover { text-decoration: underline; }
.sample { font-size: 13px; margin: 8px 0 16px; }
.metric { display: grid; grid-template-columns: max-content minmax(0,1fr) 2em; gap: 10px; align-items: center; margin: 11px 0; font-size: 13px; }
.metric > span:first-child { min-width: 108px; }
.track { background: #b49c713d; height: 6px; }
.track i { display: block; height: 100%; background: #294d40; }
.metric b { text-align: right; font-variant-numeric: tabular-nums; }
.tip { margin: 12px 0 0; line-height: 1.7; }
.tip strong { margin-right: 8px; }
</style>
