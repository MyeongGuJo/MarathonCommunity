<script setup>
import { courseNames } from '../services/reviewRating'

const props = defineProps({ owner: [String, Number], number: Number, records: Array, fresh: Number })

// Keep the same impression across devices, public profiles and changes in sort order.
function impression(id) {
  let seed = 2166136261
  for (const c of props.owner + '/' + id) seed = Math.imul(seed ^ c.charCodeAt(0), 16777619)
  seed = (seed ^ (seed >>> 16)) >>> 0
  return {
    '--shape': ['50%', '12%', '50% 50% 14% 14%', '46% 12%', '18% 18% 50% 50%', '32%'][seed % 6],
    '--ink-color': ['#882e23', '#27514b', '#344967', '#78452c'][(seed >>> 5) % 4],
    '--tilt': ((seed >>> 10) % 17 - 8) + 'deg',
  }
}
</script>

<template>
  <section class="stamp-leaf" :class="{ verso: number % 2 === 0 }">
    <div class="heading">
      <span>{{ number % 2 ? 'RUNCHELIN · 완주 도장' : 'FINISHER VISAS' }}</span>
      <span>{{ String(number).padStart(2,'0') }}</span>
    </div>
    <div class="impressions">
      <RouterLink v-for="r in records" :key="r.marathonId" :to="'/marathons/'+r.marathonId"
        :title="r.marathonName" class="stamp" :class="{ fresh: fresh === r.marathonId }"
        :style="impression(r.marathonId)">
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
  display: grid; align-content: center; text-align: center; width: min(45cqw,44cqh); aspect-ratio: 1;
  color: var(--ink-color); transform: rotate(var(--tilt)); border: 5px double;
  border-radius: var(--shape); box-shadow: inset 0 0 0 3px var(--paper), inset 0 0 0 4px currentColor;
  font: bold clamp(12px,min(3.6cqw,3.4cqh),18px)/1.25 Georgia,var(--serif);
}
.stamp b { margin: 4% 10%; padding: 3% 0; border-block: 1px solid; overflow-wrap: anywhere;
  display: -webkit-box; -webkit-box-orient: vertical; -webkit-line-clamp: 2; overflow: hidden; }
.stamp small { letter-spacing: .04em; }
.stamp:hover { transform: rotate(0deg); }
p { position: absolute; top: 40%; left: 10%; width: 80%; text-align: center; }
@media(prefers-reduced-motion:no-preference) {
  .fresh { animation: stamp .45s ease-out; }
  @keyframes stamp { from { scale: 1.4; opacity: 0; } 70% { scale: .94; } }
}
@media(max-width:790px) {
  .stamp-leaf { padding: 12px 5% 22px; }
  .heading { font-size: 12px; padding-bottom: 8px; }
  .impressions { padding: 6px 0; gap: 3%; }
  .stamp { font-size: 11px; border-width: 3px; }
}
</style>
