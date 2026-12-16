<script setup>
import { onMounted, ref } from 'vue'
import { marathonReviewSummaryRequest } from '../services/api'

const props = defineProps({ marathonId: { type: [Number, String], required: true } })
const result = ref(null)
const loading = ref(false)
const failed = ref(false)
onMounted(loadSummary)

async function loadSummary() {
  if (loading.value) return
  loading.value = true
  failed.value = false
  try {
    result.value = await marathonReviewSummaryRequest(props.marathonId)
  } catch {
    failed.value = true
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <div class="review-summary">
    <h3><span aria-hidden="true">✦</span> AI 리뷰 요약</h3>
    <div aria-live="polite">
      <p v-if="loading">AI가 후기를 요약하고 있어요…</p>
      <p v-else-if="failed">
        리뷰 요약을 불러오지 못했어요.
        <button type="button" @click="loadSummary">다시 시도</button>
      </p>
      <template v-else-if="result">
        <p v-if="!result.reviewCount">요약할 수 있는 후기가 없어요.</p>
        <div v-else class="analysis">
          <small>러너 후기 {{ result.reviewCount.toLocaleString('ko-KR') }}건 분석</small>
          <p>{{ result.summary }}</p>
          <div class="points">
            <div v-if="result.positivePoints.length">
              <strong>좋았던 점</strong>
              <ul><li v-for="point in result.positivePoints" :key="point">{{ point }}</li></ul>
            </div>
            <div v-if="result.negativePoints.length">
              <strong>아쉬웠던 점</strong>
              <ul><li v-for="point in result.negativePoints" :key="point">{{ point }}</li></ul>
            </div>
          </div>
        </div>
      </template>
    </div>
  </div>
</template>

<style scoped>
.review-summary {
  margin-top: 12px;
  padding: 0 14px;
  border: 1px solid var(--rs-rule);
  border-radius: 8px;
  background: white;
  font-size: 14px;
  overflow-wrap: anywhere;
}
h3 {
  margin: 0;
  padding: 12px 0 6px;
  color: var(--rs-red-deep);
  font-size: 15px;
}
button {
  border: 0;
  background: transparent;
  color: var(--rs-red-deep);
  font: inherit;
  text-decoration: underline;
  cursor: pointer;
}
small, ul { color: var(--rs-muted); }
p { margin: 0; padding: 4px 0 12px; line-height: 1.7; }
.points {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(min(100%, 170px), 1fr));
  gap: 14px;
  border-top: 1px solid var(--rs-rule);
  padding: 12px 0;
}
.points:empty { display: none; }
ul { margin: 4px 0 0; padding-left: 18px; }
</style>
