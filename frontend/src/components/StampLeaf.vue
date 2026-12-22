<script setup>
import { computed } from 'vue'
import { courseNames } from '../services/reviewRating'

const props = defineProps({ number: Number, records: Array, fresh: Number })

// Each outline uses a 200 × 160 viewBox. Its aspect ratio sets the printed proportions.
const dies = [
  { ratio: 1, path: 'M100 4A96 76 0 1 1 100 156A96 76 0 1 1 100 4Z' },
  { ratio: 1.42, path: 'M24 5H176L196 25V135L176 155H24L4 135V25Z' },
  { ratio: .89, path: 'M5 22Q100 -12 195 22V94Q195 135 100 157Q5 135 5 94Z' },
  { ratio: 1.36, path: 'M18 5H182Q182 19 196 19V68Q178 80 196 92V141Q182 141 182 155H18Q18 141 4 141V92Q22 80 4 68V19Q18 19 18 5Z' },
  { ratio: 1.25, path: 'M100 4A96 76 0 1 1 100 156A96 76 0 1 1 100 4Z' },
  { ratio: 1.03, path: 'M5 52C5 -12 195 -12 195 52V140Q195 155 180 155H20Q5 155 5 140Z' },
]

// A race always prints the same seal, independent of the runner and the page.
function impression(id) {
  const die = dies[id % dies.length]
  const mix = Math.imul(id, 0x9e3779b1)
  const seed = (mix ^ (mix >>> 16)) >>> 0
  const width = 36 + (seed >>> 29) + (die.ratio > 1.2 ? 3 : 0)
  return { path: die.path, style: {
    '--ratio': die.ratio,
    '--width': width + 'cqw',
    '--ink-color': ['#882e23', '#27514b', '#344967', '#78452c'][(seed >>> 5) % 4],
    '--tilt': ((seed >>> 12) % 25 - 12) + 'deg',
    '--x': ((seed >>> 9) % 9 - 4) * (48 - width) / 8 + 'cqw',
    '--y': ((seed >>> 19) % 17 - 8) + 'cqh',
  } }
}
const stamps = computed(() => props.records.map(r => ({ r, ...impression(r.marathonId) })))
</script>

<template>
  <section class="stamp-leaf" :class="{ verso: number % 2 === 0 }">
    <div class="heading">
      <span>{{ number % 2 ? 'RUNCHELIN · 완주 도장' : 'FINISHER VISAS' }}</span>
      <span>{{ String(number).padStart(2,'0') }}</span>
    </div>
    <div class="impressions">
      <RouterLink v-for="{ r, path, style } in stamps" :key="r.marathonId" :to="'/marathons/'+r.marathonId"
        :title="r.marathonName" class="stamp" :class="{ fresh: fresh === r.marathonId }"
        :style="style">
        <svg viewBox="0 0 200 160" preserveAspectRatio="none" aria-hidden="true">
          <path :d="path" stroke-width="3" />
          <path :d="path" transform="translate(6 5) scale(.94 .9375)" stroke-width="1.4" />
        </svg>
        <small>★ FINISHER ★</small>
        <b>{{ r.marathonName }}</b>
        <span>{{ courseNames[r.courseType] || r.courseType }} {{ r.finishTime }}</span>
        <small>{{ r.marathonStartDate }}</small>
      </RouterLink>
    </div>
    <p v-if="number === 1 && !records.length">기록증을 인증하면 이곳에 첫 도장이 찍혀요.</p>
  </section>
</template>

<style scoped>
.stamp-leaf {
  height: 100%; position: relative; display: flex; flex-direction: column; padding: 28px 6% 54px;
  background: linear-gradient(270deg,#47311524,transparent 9%), var(--paper);
}
.verso { background: linear-gradient(90deg,#47311524,transparent 9%), var(--paper); }
.heading { display: flex; justify-content: space-between; font: bold 14px Georgia,var(--serif); letter-spacing: .1em; border-bottom: 1px solid var(--line); padding-bottom: 14px; }
.impressions {
  flex: 1; min-height: 0; display: grid; grid-template: repeat(2,minmax(0,1fr)) / repeat(2,minmax(0,1fr));
  place-items: center; gap: 5%; padding: 4% 0; container-type: size;
  background: repeating-radial-gradient(circle,transparent 0 8px,#906c3512 9px,transparent 10px);
}
.stamp {
  position: relative; display: grid; align-content: center; text-align: center;
  width: min(var(--width), calc(38cqh * var(--ratio))); aspect-ratio: var(--ratio); min-height: 104px;
  color: var(--ink-color); translate: var(--x) clamp(-5cqh,var(--y),5cqh); transform: rotate(var(--tilt));
  font: bold clamp(11px,min(calc(var(--width) * .082),3cqh),18px)/1.2 Georgia,var(--serif);
}
.stamp svg { position: absolute; inset: 0; width: 100%; height: 100%; fill: none; stroke: currentColor; pointer-events: none; }
.stamp b { margin: .25em 12%; padding: .24em 0; border-block: 1px solid; overflow-wrap: anywhere;
  display: -webkit-box; -webkit-box-orient: vertical; -webkit-line-clamp: 2; overflow: hidden; }
.stamp small { letter-spacing: .04em; }
.stamp:hover { transform: rotate(0deg); }
p { position: absolute; top: 40%; left: 10%; width: 80%; text-align: center; }
@media(prefers-reduced-motion:no-preference) {
  .fresh { animation: stamp .45s ease-out; }
  @keyframes stamp { from { scale: 1.4; opacity: 0; } 70% { scale: .94; } }
}
@media(max-width:790px) {
  .stamp-leaf { padding: 12px 5% 34px; }
  .heading { font-size: 12px; padding-bottom: 8px; }
  .impressions { padding: 6px 0; gap: 3%; }
  .stamp { width: min(44cqw,calc(40cqh * var(--ratio))); font-size: 11px;
    translate: clamp(-1cqw,var(--x),1cqw) clamp(-2cqh,var(--y),2cqh); }
}
</style>
