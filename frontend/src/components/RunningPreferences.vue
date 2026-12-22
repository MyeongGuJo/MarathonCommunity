<script setup>
import { courseNames, ratingFields } from '../services/reviewRating'

defineProps({ disabled: Boolean, preferences: { type: Object, required: true } })
const emit = defineEmits(['choose'])
const regions = ['수도권', '서울', '경기', '인천', '강원', '대전', '세종', '충북', '충남',
  '광주', '전북', '전남', '대구', '경북', '부산', '울산', '경남', '제주']
const goals = [
  ['FINISH', '완주하기', '내 페이스로 끝까지'],
  ['RECORD', '기록 도전', '나의 최고 기록에 도전'],
  ['TRAVEL', '달리는 여행', '풍경과 여행을 함께'],
]

function choose(key, value) {
  emit('choose', key, value)
}
</script>

<template>
  <fieldset class="preferences" :disabled="disabled">
    <fieldset>
      <legend>이번 대회의 목표</legend>
      <div class="goals">
        <button v-for="[key, name, hint] in goals" :key="key" type="button"
          :aria-pressed="preferences.goal === key" @click="choose('goal', preferences.goal === key ? '' : key)">
          <b>{{ name }}</b><span>{{ hint }}</span>
        </button>
      </div>
    </fieldset>
    <div class="pair">
      <label>러닝 경력
        <select :value="preferences.experience || ''" @change="choose('experience', $event.target.value)">
          <option value="">선택 안 함</option>
          <option value="NEW">이제 시작해요</option>
          <option value="UNDER_YEAR">1년 미만</option>
          <option value="ONE_TO_THREE">1년 이상 ~ 3년 미만</option>
          <option value="THREE_PLUS">3년 이상</option>
        </select>
      </label>
      <label>참가하고 싶은 지역
        <select :value="preferences.preferredRegion || ''" @change="choose('preferredRegion', $event.target.value)">
          <option value="">전국</option>
          <option v-for="region in regions" :key="region">{{ region }}</option>
        </select>
      </label>
    </div>
    <fieldset>
      <legend>선호 거리 <small>한 가지 선택</small></legend>
      <div class="choices">
        <button v-for="(label, key) in courseNames" :key="key" type="button"
          :aria-pressed="preferences.courseType === key"
          @click="choose('courseType', preferences.courseType === key ? '' : key)">{{ label }}</button>
      </div>
    </fieldset>
    <fieldset>
      <legend>중요하게 보는 평가 <small>여러 개 선택 가능</small></legend>
      <div class="choices">
        <button v-for="field in ratingFields" :key="field.key" type="button"
          :aria-pressed="!!preferences[field.key]" @click="choose(field.key, !preferences[field.key])">
          {{ field.label.replace(' 만족도', '') }}
        </button>
      </div>
    </fieldset>
  </fieldset>
</template>

<style scoped>
.preferences { display: grid; gap: 24px; margin: 26px 0 16px; }
fieldset { border: 0; padding: 0; margin: 0; min-width: 0; }
legend, .pair label { font: 700 14px var(--serif); padding: 0; }
legend { margin-bottom: 11px; }
.pair select { margin-top: 10px; }
small { margin-left: 5px; font: 12px var(--sans); color: var(--muted); }
.pair { display: grid; grid-template-columns: repeat(2,minmax(0,1fr)); gap: 16px; }
select { width: 100%; background: transparent; border: 0; border-bottom: 1px solid #a18b69; padding: 9px 0; color: var(--ink); font: 14px var(--sans); }
.choices, .goals { display: flex; gap: 9px; flex-wrap: wrap; }
button { border: 1px solid #b09b7a; min-height: 40px; flex: 1 0 auto; padding: 6px 9px; font: 700 14px var(--sans); border-radius: 3px; }
button:hover { border-color: var(--red); }
button[aria-pressed="true"] { background: var(--pine); color: var(--paper-bright); border-color: var(--pine); }
.goals { display: grid; gap: 10px; }
.goals button { display: flex; align-items: center; justify-content: space-between; gap: 5px; flex-wrap: wrap; padding: 9px 12px; }
.goals b { font-family: var(--serif); }
.goals span { font-size: 12px; font-weight: 400; }
.goals button[aria-pressed="true"] { background: var(--red); border-color: var(--red-deep); }
</style>
