<script setup>
const gradientId = `verified-medal-gold-${Math.random().toString(36).slice(2, 9)}`
</script>

<template>
  <span class="verified-medal" title="참여 인증" aria-label="참여 인증" role="img">
    <svg viewBox="0 0 24 24" fill="none" aria-hidden="true">
      <path d="M7.5 2h4l1 6H8.8L7.5 2z" fill="#28483f" />
      <path d="M16.5 2h-4l-1 6h3.7l1.3-6z" fill="#1c352e" />
      <circle cx="12" cy="15" r="7" :fill="`url(#${gradientId})`" stroke="#7d5618" stroke-width="1.4" />
      <circle cx="12" cy="15" r="4.8" fill="#28483f" opacity="0.12" />
      <path
        d="M9.2 15.1l1.9 1.9 3.8-3.9"
        stroke="#28483f"
        stroke-width="2.1"
        stroke-linecap="round"
        stroke-linejoin="round"
      />
      <defs>
        <linearGradient :id="gradientId" x1="7" y1="9" x2="17" y2="21" gradientUnits="userSpaceOnUse">
          <stop stop-color="#f7dfa0" />
          <stop offset="0.6" stop-color="#d4a64a" />
          <stop offset="1" stop-color="#b58328" />
        </linearGradient>
      </defs>
    </svg>
  </span>
</template>

<style scoped>
.verified-medal {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 1.15em;
  height: 1.15em;
  min-width: 18px;
  min-height: 18px;
  margin-left: 5px;
  vertical-align: -0.2em;
  filter: drop-shadow(0 1px 1px rgba(36, 30, 24, 0.16));
  transition: transform 0.15s ease;
}

.verified-medal:hover {
  transform: translateY(-1px) scale(1.08);
}

.verified-medal svg {
  width: 100%;
  height: 100%;
  display: block;
}
</style>
