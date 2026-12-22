<script setup>
import { computed } from 'vue'

const props = defineProps({
  label: { type: String, default: '대회 목록 페이지네이션' },
  currentPage: {
    type: Number,
    required: true,
  },
  totalPages: {
    type: Number,
    required: true,
  },
  disabled: {
    type: Boolean,
    default: false,
  },
  maxVisible: {
    type: Number,
    default: 5,
  },
})

const emit = defineEmits(['change', 'hover-prev', 'hover-next'])

const visiblePages = computed(() => {
  const total = Math.max(1, props.totalPages)
  const max = Math.max(1, props.maxVisible)
  if (total <= max) {
    return Array.from({ length: total }, (_, idx) => idx + 1)
  }

  const half = Math.floor(max / 2)
  let start = props.currentPage - half
  if (start < 1) start = 1
  let end = start + max - 1
  if (end > total) {
    end = total
    start = Math.max(1, end - max + 1)
  }

  return Array.from({ length: end - start + 1 }, (_, idx) => start + idx)
})

const isFirstPage = computed(() => props.currentPage <= 1)
const isLastPage = computed(() => props.currentPage >= props.totalPages)

function formatPageNumber(num) {
  return String(num).padStart(2, '0')
}

function goToPage(page) {
  if (props.disabled) return
  if (page < 1 || page > props.totalPages || page === props.currentPage) return
  emit('change', page)
}

function handlePrevHover(isHovering) {
  emit('hover-prev', !isFirstPage.value && isHovering)
}

function handleNextHover(isHovering) {
  emit('hover-next', !isLastPage.value && isHovering)
}
</script>

<template>
  <nav
    v-if="totalPages > 1"
    class="course-pagination"
    :aria-label="label"
    :aria-busy="disabled ? 'true' : 'false'"
  >
    <button
      type="button"
      class="milestone-arrow milestone-prev"
      :disabled="isFirstPage"
      :aria-disabled="isFirstPage || disabled ? 'true' : undefined"
      aria-label="이전 페이지"
      @click="goToPage(currentPage - 1)"
      @mouseenter="handlePrevHover(true)"
      @mouseleave="handlePrevHover(false)"
      @focus="handlePrevHover(true)"
      @blur="handlePrevHover(false)"
    >
      ‹
    </button>

    <ol class="milestone-track">
      <li v-for="(page, index) in visiblePages" :key="page" class="milestone-step">
        <span v-if="index > 0" class="milestone-connector" aria-hidden="true" />
        <button
          type="button"
          class="milestone-node"
          :class="{ 'is-current': page === currentPage }"
          :aria-current="page === currentPage ? 'page' : undefined"
          :aria-label="`${page}페이지`"
          @click="goToPage(page)"
        >
          {{ formatPageNumber(page) }}
        </button>
      </li>
    </ol>

    <button
      type="button"
      class="milestone-arrow milestone-next"
      :disabled="isLastPage"
      :aria-disabled="isLastPage || disabled ? 'true' : undefined"
      aria-label="다음 페이지"
      @click="goToPage(currentPage + 1)"
      @mouseenter="handleNextHover(true)"
      @mouseleave="handleNextHover(false)"
      @focus="handleNextHover(true)"
      @blur="handleNextHover(false)"
    >
      ›
    </button>
  </nav>
</template>

<style scoped>
.course-pagination {
  display: inline-flex;
  align-items: center;
  gap: 10px;
  user-select: none;
}

.milestone-arrow {
  width: 30px;
  height: 30px;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  font-family: Georgia, serif;
  font-size: 22px;
  line-height: 1;
  color: #5b5040;
  transition:
    color 0.18s ease,
    transform 0.18s ease,
    opacity 0.18s ease;
}

.milestone-arrow:not(:disabled):hover {
  color: var(--red);
}

.milestone-prev:not(:disabled):hover {
  transform: translateX(-2px);
}

.milestone-next:not(:disabled):hover {
  transform: translateX(2px);
}

.milestone-arrow:disabled {
  color: #a6987e;
  opacity: 0.42;
  cursor: not-allowed;
}

.milestone-track {
  display: flex;
  align-items: center;
  list-style: none;
  margin: 0;
  padding: 4px 2px;
}

.milestone-step {
  display: flex;
  align-items: center;
}

.milestone-connector {
  width: 18px;
  height: 1.5px;
  background: #b5a282;
  flex: none;
}

.milestone-node {
  position: relative;
  width: 36px;
  height: 36px;
  border-radius: 50%;
  border: 1.5px solid #b5a07a;
  background: var(--paper-bright);
  color: #4b4335;
  font-family: Georgia, var(--serif);
  font-size: 13px;
  font-weight: 700;
  letter-spacing: -0.02em;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  transition:
    background-color 0.2s ease,
    border-color 0.2s ease,
    color 0.2s ease,
    transform 0.2s ease,
    box-shadow 0.2s ease;
}

.milestone-node:not(.is-current):hover {
  border-color: var(--red);
  color: var(--red);
  transform: translateY(-1px);
  box-shadow: 0 3px 8px rgba(116, 40, 31, 0.14);
}

/* Current page: burgundy circle with outer dashed milestone ring */
.milestone-node.is-current {
  background: var(--red);
  border-color: var(--red);
  color: #ffefc9;
  box-shadow: 0 3px 9px rgba(116, 40, 31, 0.28);
}

.milestone-node.is-current::after {
  content: '';
  position: absolute;
  inset: -5px;
  border-radius: 50%;
  border: 1.5px dashed rgba(146, 46, 36, 0.72);
  pointer-events: none;
}

@media (max-width: 600px) {
  .course-pagination {
    gap: 4px;
  }

  .milestone-connector {
    width: 10px;
  }

  .milestone-node {
    width: 32px;
    height: 32px;
    font-size: 12px;
  }

  .milestone-node.is-current::after {
    inset: -4px;
  }
}
</style>
