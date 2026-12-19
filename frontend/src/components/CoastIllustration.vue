<script setup>
import { onMounted, ref } from 'vue'

defineProps({
  ariaLabel: {
    type: String,
    default: '부산 해안과 다리를 그린 여행 포스터',
  },
})

const canvasRef = ref(null)

function drawCoast(canvas) {
  const c = canvas?.getContext?.('2d')
  if (!c) return

  const fill = (color, path) => {
    c.fillStyle = color
    c.fill(new Path2D(path))
  }
  const rect = (color, x, y, w, h) => {
    c.fillStyle = color
    c.fillRect(x, y, w, h)
  }

  const ink = '#173f43'
  const gold = '#fbd894'
  const coral = '#d95332'

  rect('#f5d69e', 0, 0, 900, 610)
  c.fillStyle = coral
  c.beginPath()
  c.arc(570, 194, 115, 0, Math.PI * 2)
  c.fill()
  for (let y = 180; y < 330; y += 13) rect('#f5d69e', 430, y, 280, 2)

  fill('#a7b39c', 'M0 250L164 169L251 221L371 180L531 271L731 218L900 128V375H0Z')
  fill('#587c73', 'M0 176L156 238L273 200L462 298L728 252L900 201V360H0Z')
  rect('#368083', 0, 318, 900, 292)

  for (let i = 0; i < 95; i++) {
    rect(i % 3 ? '#80b3a0' : gold, (i * 179) % 910, 329 + ((i * 37) % 264), 12 + (i % 9) * 6, 2)
  }
  for (let i = 0; i < 18; i++) {
    rect('#f5c381', 525 + 35 * Math.sin(i * 9), 325 + i * 9, 40 + (i % 6) * 18, 4)
  }

  rect(ink, 0, 288, 900, 9)
  for (const x of [215, 730]) {
    rect(ink, x - 6, 107, 12, 239)
    rect(ink, x - 13, 338, 26, 9)
  }
  for (let x = 0; x < 900; x++) {
    const y =
      x < 215
        ? 110 + (215 - x) * 0.68
        : x > 730
          ? 110 + (x - 730) * 0.68
          : 257 - 147 * ((x - 472.5) / 257.5) ** 2
    rect(ink, x, y, 2, 5)
    if (x % 19 === 0) rect(ink, x, y, 2, 288 - y)
  }

  fill(ink, 'M0 306L140 353L272 365L406 417L270 457L0 510ZM900 382L802 423L733 484L556 505L400 610H900Z')
  fill('#d39354', 'M0 610V432Q91 393 256 408Q492 421 351 483Q243 521 631 610Z')
  fill(
    '#f6dfad',
    'M0 510Q86 419 260 426Q404 432 279 485Q184 533 396 610H364Q149 530 271 482Q379 434 256 431Q83 430 0 528Z',
  )

  for (const [x, y, k] of [
    [70, 143, 1],
    [135, 240, 0.6],
    [830, 320, 0.63],
    [885, 240, 0.92],
  ]) {
    c.save()
    c.translate(x, y)
    c.scale(k, k)
    fill(ink, 'M-8 290L-2 0L7 290ZM0 0L-53 110L-26 104L-81 182L-42 174L-105 252H98L44 177L80 184L28 104L55 111Z')
    c.restore()
  }

  for (const [x, y] of [
    [323, 116],
    [375, 85],
    [411, 129],
  ]) {
    fill(ink, `M${x} ${y}q12 -3 22 7q9 -11 24 -10q-15 4 -24 17Z`)
  }

  const pixels = c.getImageData(0, 0, 900, 610)
  for (let i = 0; i < pixels.data.length; i += 4) {
    const grain = (Math.random() - 0.5) * 29
    for (let channel = 0; channel < 3; channel++) {
      pixels.data[i + channel] += grain
    }
  }
  c.putImageData(pixels, 0, 0)
}

onMounted(() => {
  drawCoast(canvasRef.value)
})
</script>

<template>
  <canvas ref="canvasRef" width="900" height="610" role="img" :aria-label="ariaLabel" />
</template>
