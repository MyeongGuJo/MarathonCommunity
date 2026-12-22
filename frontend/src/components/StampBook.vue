<script setup>
import { computed, onBeforeUnmount, ref } from 'vue'
import BookPagination from './BookPagination.vue'
import BookPageTurn from './BookPageTurn.vue'
import StampLeaf from './StampLeaf.vue'

const props = defineProps({
  records: { type: Array, required: true },
  owner: { type: [String, Number], required: true },
  fresh: Number,
})
const perLeaf = 4
const total = computed(() => Math.max(1, Math.ceil(props.records.length / (perLeaf * 2))))
const current = ref(1)
const target = ref(1)
const turning = computed(() => current.value !== target.value)
const forward = computed(() => target.value > current.value)
const left = computed(() => Math.min(current.value, target.value) * 2 - 1)
const right = computed(() => Math.max(current.value, target.value) * 2)
const peelPrev = ref(false)
const peelNext = ref(false)
let timer

function leaf(number) {
  return props.records.slice((number-1) * perLeaf, number * perLeaf)
}
function turn(page) {
  if (turning.value || page < 1 || page > total.value || page === current.value) return
  target.value = page
  peelPrev.value = peelNext.value = false
  if (window.matchMedia('(prefers-reduced-motion: reduce), (max-width: 790px)').matches) {
    current.value = page
    return
  }
  timer = setTimeout(() => { current.value = page }, 680)
}
onBeforeUnmount(() => clearTimeout(timer))
</script>

<template>
  <div class="atlas-book">
    <BookPageTurn :is-turning="turning" :direction="forward ? 'next' : 'prev'"
      :peel-prev-hint="peelPrev" :peel-next-hint="peelNext"
      :can-turn-prev="current > 1" :can-turn-next="current < total"
      @turn-prev="turn(current-1)" @turn-next="turn(current+1)">
      <template #left-base>
        <StampLeaf :records="leaf(left)" :number="left" :owner="owner" :fresh="fresh" />
      </template>
      <template #right-base>
        <StampLeaf :records="leaf(right)" :number="right" :owner="owner" :fresh="fresh" />
      </template>
      <template #leaf-front>
        <StampLeaf inert :records="leaf(left+1)" :number="left+1" :owner="owner" />
      </template>
      <template #leaf-back>
        <StampLeaf inert :records="leaf(right-1)" :number="right-1" :owner="owner" />
      </template>
    </BookPageTurn>
  </div>
  <div class="stamp-bar">
    <strong>완주 {{ records.length }}회</strong>
    <slot />
    <BookPagination label="완주 도장 페이지" :current-page="current" :total-pages="total"
      :disabled="turning" @change="turn" @hover-prev="peelPrev = $event" @hover-next="peelNext = $event" />
  </div>
</template>

<style scoped>
.stamp-bar { display: flex; flex-wrap: wrap; align-items: center; gap: 16px; margin: 20px 0; }
.stamp-bar :deep(nav) { margin-left: auto; }
@media(max-width:790px) {
  .atlas-book :deep(.book-spread-base) { grid-template-columns: 100%; grid-template-rows: repeat(2, 50%); }
}
</style>
