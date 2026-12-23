<script setup>
import { onMounted, ref } from 'vue'
import { marathonReviewSummaryRequest } from '../services/api'

const props = defineProps({
  marathonId: { type: [Number, String], required: true },
  year: Number,
})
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
  <div class="review-summary note">
    <h3 class="summary-heading"><span aria-hidden="true">✦</span> {{ year ? year + '년 ' : '' }}AI 리뷰 요약</h3>
    <div aria-live="polite">
      <p v-if="loading" class="status-text">AI가 후기를 요약하고 있어요…</p>
      <p v-else-if="failed" class="status-text">
        리뷰 요약을 불러오지 못했어요.
        <button type="button" class="retry-link" @click="loadSummary">다시 시도</button>
      </p>
      <template v-else-if="result">
        <p v-if="!result.reviewCount" class="status-text">요약할 수 있는 후기가 없어요.</p>
        <div v-else class="analysis">
          <small class="analysis-count">러너 후기 {{ result.reviewCount.toLocaleString('ko-KR') }}건 분석</small>
          <p class="summary-text">{{ result.summary }}</p>
          <details
            v-if="result.positivePoints.length || result.negativePoints.length"
            class="points-toggle"
          >
            <summary>좋았던 점 · 참고할 점 보기</summary>
            <div class="points">
              <div v-if="result.positivePoints.length">
                <b>러너들이 좋았던 점</b>
                <ul>
                  <li v-for="point in result.positivePoints" :key="point">{{ point }}</li>
                </ul>
              </div>
              <div v-if="result.negativePoints.length">
                <b>참가 전 참고할 점</b>
                <ul>
                  <li v-for="point in result.negativePoints" :key="point">{{ point }}</li>
                </ul>
              </div>
            </div>
          </details>
        </div>
      </template>
    </div>
  </div>
</template>

<style scoped>
.review-summary {
  margin: 18px 0;
  font-size: 14px;
  overflow-wrap: anywhere;
}

.summary-heading {
  margin: 0 0 8px;
  color: var(--red, #922e24);
  font-size: 15px;
  font-weight: 700;
}

.status-text {
  margin: 0;
}

.retry-link {
  margin-left: 6px;
  color: var(--red, #922e24);
  font-weight: 700;
  text-decoration: underline;
}

.analysis-count {
  display: block;
  margin-bottom: 6px;
}

.summary-text {
  margin: 0;
  color: var(--ink, #292e28);
  line-height: 1.75;
}

.points-toggle {
  margin: 12px 0 0;
  border-top: 1px solid var(--line, #cbbb9b);
  padding-top: 10px;
}

.points-toggle summary {
  cursor: pointer;
  color: var(--red, #922e24);
  font-weight: 700;
  font-size: 13px;
}

.points {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(min(100%, 170px), 1fr));
  gap: 14px;
  margin-top: 12px;
}

.points b {
  display: block;
  color: var(--ink, #292e28);
  margin-bottom: 4px;
}

ul {
  margin: 0;
  padding-left: 18px;
  color: var(--muted, #605e5b);
}
</style>
