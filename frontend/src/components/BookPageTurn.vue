<script setup>
import { ref } from 'vue'

const props = defineProps({
  isTurning: {
    type: Boolean,
    default: false,
  },
  direction: {
    type: String,
    default: 'next', // 'next' | 'prev'
  },
  peelNextHint: {
    type: Boolean,
    default: false,
  },
  peelPrevHint: {
    type: Boolean,
    default: false,
  },
  canTurnNext: {
    type: Boolean,
    default: false,
  },
  canTurnPrev: {
    type: Boolean,
    default: false,
  },
})

const emit = defineEmits(['turn-next', 'turn-prev'])

const rightCornerHovered = ref(false)
const leftCornerHovered = ref(false)

// Touch swipe handling (mobile horizontal swipe without blocking vertical scroll)
const SWIPE_MIN_DISTANCE = 48
const SWIPE_HORIZONTAL_RATIO = 1.4
let touchStartX = 0
let touchStartY = 0
let trackingTouch = false

function onTouchStart(event) {
  if (props.isTurning || event.touches.length !== 1) return
  const touch = event.touches[0]
  touchStartX = touch.clientX
  touchStartY = touch.clientY
  trackingTouch = true
}

function onTouchEnd(event) {
  if (!trackingTouch || props.isTurning) {
    trackingTouch = false
    return
  }
  trackingTouch = false
  const touch = event.changedTouches?.[0]
  if (!touch) return

  const deltaX = touch.clientX - touchStartX
  const deltaY = touch.clientY - touchStartY

  if (
    Math.abs(deltaX) >= SWIPE_MIN_DISTANCE &&
    Math.abs(deltaX) > Math.abs(deltaY) * SWIPE_HORIZONTAL_RATIO
  ) {
    if (deltaX < 0 && props.canTurnNext) {
      emit('turn-next')
    } else if (deltaX > 0 && props.canTurnPrev) {
      emit('turn-prev')
    }
  }
}

function onTouchCancel() {
  trackingTouch = false
}

function onNextCornerClick() {
  if (props.canTurnNext && !props.isTurning) {
    rightCornerHovered.value = false
    emit('turn-next')
  }
}

function onPrevCornerClick() {
  if (props.canTurnPrev && !props.isTurning) {
    leftCornerHovered.value = false
    emit('turn-prev')
  }
}
</script>

<template>
  <div
    class="book-turn-stage"
    :class="{
      'is-turning': isTurning,
      'dir-next': isTurning && direction === 'next',
      'dir-prev': isTurning && direction === 'prev',
      'is-peeling-next': !isTurning && canTurnNext && (peelNextHint || rightCornerHovered),
      'is-peeling-prev': !isTurning && canTurnPrev && (peelPrevHint || leftCornerHovered),
    }"
    @touchstart.passive="onTouchStart"
    @touchend.passive="onTouchEnd"
    @touchcancel.passive="onTouchCancel"
  >
    <!-- Fixed-size two-page spread -->
    <div class="book-spread-base">
      <div class="book-half book-half-left">
        <slot name="left-base" />
        <div v-if="isTurning" class="book-half-shadow book-shadow-left" aria-hidden="true" />
      </div>

      <div class="book-half book-half-right">
        <slot name="right-base" />
        <div v-if="isTurning" class="book-half-shadow book-shadow-right" aria-hidden="true" />
      </div>
    </div>

    <!-- Temporary 3D turning leaf (rotates around the central spine) -->
    <div v-if="isTurning" class="book-leaf" aria-hidden="true">
      <div class="book-leaf-face book-leaf-front">
        <slot name="leaf-front" />
        <div class="book-leaf-light book-leaf-front-light" />
      </div>

      <div class="book-leaf-face book-leaf-back">
        <slot name="leaf-back" />
        <div class="book-leaf-light book-leaf-back-light" />
      </div>
    </div>

    <!-- Bottom-left page curl (Previous Page) -->
    <button
      v-if="canTurnPrev && !isTurning"
      type="button"
      class="book-corner-btn book-corner-prev"
      aria-label="이전 페이지로 넘기기"
      title="이전 페이지로 넘기기"
      @mouseenter="leftCornerHovered = true"
      @mouseleave="leftCornerHovered = false"
      @focus="leftCornerHovered = true"
      @blur="leftCornerHovered = false"
      @click="onPrevCornerClick"
    >
      <span class="book-corner-fold fold-left" aria-hidden="true" />
      <!-- <span class="book-corner-label label-left">← 이전</span> -->
    </button>

    <!-- Bottom-right page curl (Next Page) -->
    <button
      v-if="canTurnNext && !isTurning"
      type="button"
      class="book-corner-btn book-corner-next"
      aria-label="다음 페이지로 넘기기"
      title="다음 페이지로 넘기기"
      @mouseenter="rightCornerHovered = true"
      @mouseleave="rightCornerHovered = false"
      @focus="rightCornerHovered = true"
      @blur="rightCornerHovered = false"
      @click="onNextCornerClick"
    >
      <!-- <span class="book-corner-label label-right">다음 →</span> -->
      <span class="book-corner-fold fold-right" aria-hidden="true" />
    </button>
  </div>
</template>

<style scoped>
.book-turn-stage {
  position: relative;
  perspective: 2400px;
  perspective-origin: 50% 50%;
  touch-action: pan-y;
}

/* Fixed desktop height guarantees cover, inner pages, and turning leaf never resize or stretch */
.book-spread-base {
  display: grid;
  grid-template-columns: 1fr 1fr;
  height: var(--page-height);
  position: relative;
  z-index: 1;
}

.book-half {
  position: relative;
  min-width: 0;
  height: 100%;
  overflow: hidden;
  display: flex;
  flex-direction: column;
}

.book-half > :deep(*) {
  flex: 1;
  height: 100%;
}

/* Cast shadows on left and right base pages during turn */
.book-half-shadow {
  position: absolute;
  inset: 0;
  pointer-events: none;
  z-index: 6;
}

.dir-next .book-shadow-right {
  background: linear-gradient(
    90deg,
    rgba(48, 28, 12, 0.28) 0%,
    rgba(48, 28, 12, 0.12) 32%,
    rgba(48, 28, 12, 0.02) 68%,
    transparent 100%
  );
  animation: shadowRevealRight 680ms cubic-bezier(0.25, 0.62, 0.34, 1) forwards;
}

.dir-next .book-shadow-left {
  background: linear-gradient(
    270deg,
    rgba(48, 28, 12, 0.28) 0%,
    rgba(48, 28, 12, 0.1) 34%,
    transparent 75%
  );
  animation: shadowCoverLeft 680ms cubic-bezier(0.25, 0.62, 0.34, 1) forwards;
}

.dir-prev .book-shadow-left {
  background: linear-gradient(
    270deg,
    rgba(48, 28, 12, 0.28) 0%,
    rgba(48, 28, 12, 0.12) 32%,
    transparent 72%
  );
  animation: shadowRevealLeft 680ms cubic-bezier(0.25, 0.62, 0.34, 1) forwards;
}

.dir-prev .book-shadow-right {
  background: linear-gradient(
    90deg,
    rgba(48, 28, 12, 0.28) 0%,
    rgba(48, 28, 12, 0.1) 34%,
    transparent 75%
  );
  animation: shadowCoverRight 680ms cubic-bezier(0.25, 0.62, 0.34, 1) forwards;
}

/* 3D Turning Leaf (exact match to half width & full fixed height) */
.book-leaf {
  position: absolute;
  top: 0;
  left: 50%;
  width: 50%;
  height: 100%;
  z-index: 12;
  transform-origin: left center;
  transform-style: preserve-3d;
  pointer-events: none;
  will-change: transform;
}

.dir-next .book-leaf {
  animation: spreadTurnNext 680ms cubic-bezier(0.32, 0.08, 0.24, 1) forwards;
}

.dir-prev .book-leaf {
  animation: spreadTurnPrev 680ms cubic-bezier(0.32, 0.08, 0.24, 1) forwards;
}

.book-leaf-face {
  position: absolute;
  inset: 0;
  height: 100%;
  display: flex;
  flex-direction: column;
  backface-visibility: hidden;
  -webkit-backface-visibility: hidden;
  overflow: hidden;
  background: var(--paper);
}

.book-leaf-face > :deep(*) {
  flex: 1;
  height: 100%;
}

.book-leaf-front {
  box-shadow:
    inset 14px 0 20px -12px rgba(56, 32, 14, 0.24),
    3px 0 12px rgba(48, 28, 12, 0.16);
}

.book-leaf-back {
  transform: rotateY(180deg);
  box-shadow:
    inset -14px 0 20px -12px rgba(56, 32, 14, 0.24),
    -3px 0 12px rgba(48, 28, 12, 0.16);
}

.book-leaf-light {
  position: absolute;
  inset: 0;
  pointer-events: none;
  z-index: 8;
}

.dir-next .book-leaf-front-light {
  background: linear-gradient(
    90deg,
    rgba(48, 28, 12, 0.06) 0%,
    rgba(255, 250, 235, 0.26) 46%,
    rgba(48, 28, 12, 0.2) 100%
  );
  animation: leafLightFadeOut 680ms ease-in-out forwards;
}

.dir-next .book-leaf-back-light {
  background: linear-gradient(
    270deg,
    rgba(48, 28, 12, 0.18) 0%,
    rgba(255, 250, 235, 0.24) 48%,
    rgba(48, 28, 12, 0.05) 100%
  );
  animation: leafLightFadeIn 680ms ease-in-out forwards;
}

.dir-prev .book-leaf-back-light {
  background: linear-gradient(
    270deg,
    rgba(48, 28, 12, 0.06) 0%,
    rgba(255, 250, 235, 0.26) 46%,
    rgba(48, 28, 12, 0.2) 100%
  );
  animation: leafLightFadeOut 680ms ease-in-out forwards;
}

.dir-prev .book-leaf-front-light {
  background: linear-gradient(
    90deg,
    rgba(48, 28, 12, 0.18) 0%,
    rgba(255, 250, 235, 0.24) 48%,
    rgba(48, 28, 12, 0.05) 100%
  );
  animation: leafLightFadeIn 680ms ease-in-out forwards;
}

/* Dual Bottom Page Curl Controls (generous hit area in dedicated bottom gutter) */
.book-corner-btn {
  position: absolute;
  bottom: 0;
  height: 52px;
  min-width: 112px;
  z-index: 9;
  display: inline-flex;
  align-items: flex-end;
  padding: 0;
  border: 0;
  background: transparent;
  color: #6b5e4a;
  transition: color 0.22s ease;
}

.book-corner-prev {
  left: 0;
  justify-content: flex-start;
}

.book-corner-next {
  right: 0;
  justify-content: flex-end;
}

.book-corner-label {
  font-family: var(--serif);
  font-size: 12.5px;
  font-weight: 700;
  line-height: 1;
  padding-bottom: 14px;
  transition:
    color 0.22s ease,
    transform 0.22s ease;
}

.label-left {
  padding-left: 46px;
}

.label-right {
  padding-right: 46px;
}

.book-corner-fold {
  position: absolute;
  bottom: 0;
  width: 34px;
  height: 34px;
  transition:
    width 0.25s cubic-bezier(0.22, 0.61, 0.36, 1),
    height 0.25s cubic-bezier(0.22, 0.61, 0.36, 1),
    box-shadow 0.25s ease;
}

.fold-right {
  right: 0;
  background: linear-gradient(
    135deg,
    #fbf4e2 0%,
    #eadbb9 46%,
    #cbb68f 50%,
    rgba(116, 86, 48, 0.22) 52%,
    #dfd1b1 56%,
    #d4c39e 100%
  );
  box-shadow: -3px -3px 8px rgba(72, 48, 20, 0.18);
  border-top-left-radius: 3px;
}

.fold-left {
  left: 0;
  background: linear-gradient(
    225deg,
    #fbf4e2 0%,
    #eadbb9 46%,
    #cbb68f 50%,
    rgba(116, 86, 48, 0.22) 52%,
    #dfd1b1 56%,
    #d4c39e 100%
  );
  box-shadow: 3px -3px 8px rgba(72, 48, 20, 0.18);
  border-top-right-radius: 3px;
}

.is-peeling-next .book-corner-next,
.is-peeling-prev .book-corner-prev {
  color: var(--red);
}

.is-peeling-next .fold-right {
  width: 46px;
  height: 46px;
  box-shadow: -5px -5px 12px rgba(72, 48, 20, 0.26);
}

.is-peeling-next .label-right {
  transform: translateX(-4px);
}

.is-peeling-prev .fold-left {
  width: 46px;
  height: 46px;
  box-shadow: 5px -5px 12px rgba(72, 48, 20, 0.26);
}

.is-peeling-prev .label-left {
  transform: translateX(4px);
}

/* Desktop 3D spread turn keyframes */
@keyframes spreadTurnNext {
  0% {
    transform: rotateY(0deg) translateZ(0px);
  }
  12% {
    transform: rotateY(-12deg) translateZ(4px);
  }
  50% {
    transform: rotateY(-92deg) translateZ(10px);
  }
  100% {
    transform: rotateY(-180deg) translateZ(0px);
  }
}

@keyframes spreadTurnPrev {
  0% {
    transform: rotateY(-180deg) translateZ(0px);
  }
  50% {
    transform: rotateY(-88deg) translateZ(10px);
  }
  88% {
    transform: rotateY(-10deg) translateZ(4px);
  }
  100% {
    transform: rotateY(0deg) translateZ(0px);
  }
}

@keyframes shadowRevealRight {
  0% {
    opacity: 0.95;
  }
  52% {
    opacity: 0.5;
  }
  100% {
    opacity: 0;
  }
}

@keyframes shadowCoverLeft {
  0% {
    opacity: 0;
  }
  48% {
    opacity: 0.15;
  }
  100% {
    opacity: 0.7;
  }
}

@keyframes shadowRevealLeft {
  0% {
    opacity: 0.95;
  }
  52% {
    opacity: 0.5;
  }
  100% {
    opacity: 0;
  }
}

@keyframes shadowCoverRight {
  0% {
    opacity: 0;
  }
  48% {
    opacity: 0.15;
  }
  100% {
    opacity: 0.7;
  }
}

@keyframes leafLightFadeOut {
  0% {
    opacity: 0;
  }
  45% {
    opacity: 0.9;
  }
  55% {
    opacity: 0.4;
  }
  100% {
    opacity: 0;
  }
}

@keyframes leafLightFadeIn {
  0% {
    opacity: 0;
  }
  48% {
    opacity: 0.85;
  }
  100% {
    opacity: 0;
  }
}

/* Mobile responsive: stacked layout with contained 3D page turn */
@media (max-width: 790px) {
  .book-turn-stage {
    perspective: 1400px;
    overflow-x: clip;
  }

  .book-spread-base {
    grid-template-columns: 1fr;
    height: auto;
  }

  .book-half {
    height: auto;
  }

  .book-leaf {
    left: 0;
    width: 100%;
    transform-origin: left center;
  }

  .dir-next .book-leaf {
    animation: mobileTurnNext 540ms cubic-bezier(0.32, 0.08, 0.24, 1) forwards;
  }

  .dir-prev .book-leaf {
    animation: mobileTurnPrev 540ms cubic-bezier(0.32, 0.08, 0.24, 1) forwards;
  }

  .book-corner-fold {
    width: 28px;
    height: 28px;
  }

  .label-left {
    padding-left: 36px;
  }

  .label-right {
    padding-right: 36px;
  }
}

@keyframes mobileTurnNext {
  0% {
    transform: rotateY(0deg);
    opacity: 1;
  }
  20% {
    transform: rotateY(-18deg);
    opacity: 1;
  }
  75% {
    transform: rotateY(-82deg);
    opacity: 0.9;
  }
  100% {
    transform: rotateY(-102deg);
    opacity: 0;
  }
}

@keyframes mobileTurnPrev {
  0% {
    transform: rotateY(-102deg);
    opacity: 0;
  }
  25% {
    transform: rotateY(-80deg);
    opacity: 0.9;
  }
  82% {
    transform: rotateY(-14deg);
    opacity: 1;
  }
  100% {
    transform: rotateY(0deg);
    opacity: 1;
  }
}

@media (prefers-reduced-motion: reduce) {
  .book-leaf,
  .book-half-shadow,
  .book-leaf-light,
  .book-corner-fold,
  .book-corner-label {
    animation: none !important;
    transition: none !important;
  }
}
</style>
