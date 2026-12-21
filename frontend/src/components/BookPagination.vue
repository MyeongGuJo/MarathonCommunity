<script setup>
import { computed } from 'vue'

const props = defineProps({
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

const emit = defineEmits(['change', 'hover-next'])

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

function goToPage(page) {
  if (props.disabled) return
  if (page < 1 || page > props.totalPages || page === props.currentPage) return
  emit('change', page)
}

function handleNextHover(isHovering) {
  if (isLastPage.value) {
    emit('hover-next', false)
    return
  }
  emit('hover-next', isHovering)
}
</script>

<template>
  <nav
    v-if="totalPages > 1"
    class="book-pagination"
    aria-label="대회 목록 페이지네이션"
    :aria-busy="disabled ? 'true' : 'false'"
  >
    <div class="book-pagination-ornament" aria-hidden="true">
      <span class="ornament-line" />
      <span class="ornament-fleuron">❦</span>
      <span class="ornament-line" />
    </div>

    <div class="book-pagination-controls">
      <button
        type="button"
        class="book-nav-btn book-nav-prev"
        :disabled="isFirstPage"
        :aria-disabled="isFirstPage || disabled ? 'true' : undefined"
        @click="goToPage(currentPage - 1)"
      >
        <span class="book-nav-arrow" aria-hidden="true">←</span>
        <span class="book-nav-label">이전 장</span>
      </button>

      <ol class="book-page-numbers">
        <li v-for="page in visiblePages" :key="page">
          <button
            type="button"
            class="book-page-btn"
            :class="{ 'is-current': page === currentPage }"
            :aria-current="page === currentPage ? 'page' : undefined"
            :aria-label="`${page}쪽`"
            @click="goToPage(page)"
          >
            <span class="book-page-num">{{ page }}</span>
          </button>
        </li>
      </ol>

      <button
        type="button"
        class="book-nav-btn book-nav-next"
        :disabled="isLastPage"
        :aria-disabled="isLastPage || disabled ? 'true' : undefined"
        @click="goToPage(currentPage + 1)"
        @mouseenter="handleNextHover(true)"
        @mouseleave="handleNextHover(false)"
        @focus="handleNextHover(true)"
        @blur="handleNextHover(false)"
      >
        <span class="book-nav-label">다음 장</span>
        <span class="book-nav-arrow" aria-hidden="true">→</span>
      </button>
    </div>

    <p class="book-page-folio" aria-live="polite">
      <span class="folio-current">{{ currentPage }}</span>
      <span class="folio-sep"> / </span>
      <span class="folio-total">{{ totalPages }} 쪽</span>
    </p>
  </nav>
</template>

<style scoped>
.book-pagination {
  margin-top: 12px;
  padding-top: 2px;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 6px;
  user-select: none;
}

.book-pagination-ornament {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 12px;
  width: min(260px, 78%);
  color: #9b8868;
}

.ornament-line {
  flex: 1;
  height: 1px;
  background: linear-gradient(90deg, transparent, #b8a381 45%, #b8a381 55%, transparent);
}

.ornament-fleuron {
  font-family: Georgia, var(--serif);
  font-size: 13px;
  line-height: 1;
  color: var(--red);
  opacity: 0.82;
}

.book-pagination-controls {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 12px;
  width: 100%;
}

.book-nav-btn {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 6px 10px;
  font-family: var(--serif);
  font-size: 13px;
  font-weight: 700;
  color: #4b4335;
  border-bottom: 1px solid transparent;
  transition:
    color 0.2s ease,
    border-color 0.2s ease,
    transform 0.2s ease,
    opacity 0.2s ease;
  white-space: nowrap;
}

.book-nav-arrow {
  font-family: Georgia, serif;
  font-weight: 400;
  font-size: 15px;
  line-height: 1;
  transition: transform 0.22s ease;
}

.book-nav-btn:not(:disabled):hover {
  color: var(--red);
  border-bottom-color: rgba(146, 46, 36, 0.35);
}

.book-nav-prev:not(:disabled):hover .book-nav-arrow {
  transform: translateX(-3px);
}

.book-nav-next:not(:disabled):hover .book-nav-arrow {
  transform: translateX(3px);
}

.book-nav-btn:disabled {
  color: #9e917a;
  opacity: 0.42;
  cursor: not-allowed;
}

.book-page-numbers {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 4px;
  list-style: none;
  margin: 0;
  padding: 0;
}

.book-page-btn {
  position: relative;
  min-width: 28px;
  height: 32px;
  padding: 0 6px;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  font-family: Georgia, var(--serif);
  font-size: 13.5px;
  font-weight: 600;
  color: #514839;
  transition:
    color 0.2s ease,
    transform 0.2s ease;
}

.book-page-btn:not(.is-current):hover {
  color: var(--red);
  transform: translateY(-1px);
}

.book-page-btn:not(.is-current)::after {
  content: '';
  position: absolute;
  left: 7px;
  right: 7px;
  bottom: 6px;
  height: 1px;
  background: var(--red);
  opacity: 0;
  transform: scaleX(0.4);
  transition:
    opacity 0.2s ease,
    transform 0.2s ease;
}

.book-page-btn:not(.is-current):hover::after {
  opacity: 0.6;
  transform: scaleX(1);
}

/* Burgundy ribbon bookmark for the current page */
.book-page-btn.is-current {
  color: #ffefc9;
  font-weight: 700;
  padding-bottom: 5px;
  z-index: 1;
}

.book-page-btn.is-current::before {
  content: '';
  position: absolute;
  inset: 0 2px 0 2px;
  background: linear-gradient(180deg, #a13428 0%, var(--red) 55%, #732018 100%);
  clip-path: polygon(0 0, 100% 0, 100% 100%, 50% 80%, 0 100%);
  box-shadow: 0 3px 6px rgba(68, 22, 16, 0.28);
  z-index: -1;
}

.book-page-btn.is-current::after {
  content: '';
  position: absolute;
  top: 2px;
  left: 5px;
  right: 5px;
  height: 1px;
  background: rgba(244, 211, 154, 0.55);
  pointer-events: none;
}

.book-page-num {
  position: relative;
  z-index: 1;
  line-height: 1;
}

.book-page-folio {
  margin: 0;
  font-family: Georgia, var(--serif);
  font-size: 12px;
  letter-spacing: 0.06em;
  color: #776c59;
}

.folio-current {
  color: var(--red);
  font-weight: 700;
}

.folio-sep {
  margin: 0 4px;
  color: #a9997d;
}

@media (max-width: 790px) {
  .book-pagination {
    gap: 8px;
    margin-top: 14px;
  }

  .book-pagination-controls {
    gap: 6px;
  }

  .book-nav-btn {
    padding: 5px 6px;
    font-size: 12px;
    gap: 4px;
  }

  .book-page-btn {
    min-width: 28px;
    height: 34px;
    font-size: 13px;
  }
}

@media (max-width: 420px) {
  .book-pagination-controls {
    gap: 2px;
  }

  .book-nav-btn {
    padding: 5px 4px;
    font-size: 11.5px;
  }

  .book-page-numbers {
    gap: 1px;
  }

  .book-page-btn {
    min-width: 26px;
    height: 32px;
    padding: 0 4px;
  }
}
</style>
