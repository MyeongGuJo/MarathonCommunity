<script setup>
import { onBeforeUnmount, onMounted, ref, watch } from 'vue'
import L from 'leaflet'
import 'leaflet/dist/leaflet.css'

const props = defineProps({
  feature: {
    type: Object,
    required: true,
  },
  reconstructed: {
    type: Boolean,
    default: false,
  },
})

const mapElement = ref(null)
const tileError = ref(false)
let map = null
let layerGroup = null
let routeLayer = null

function isValidPosition(point) {
  return Array.isArray(point)
    && Number.isFinite(point[0])
    && Number.isFinite(point[1])
    && Math.abs(point[0]) <= 180
    && Math.abs(point[1]) <= 90
}

function fitCourse() {
  if (!map || !routeLayer) return
  const bounds = routeLayer.getBounds()
  if (bounds.isValid()) {
    map.fitBounds(bounds, { padding: [28, 28], maxZoom: 18, animate: false })
  }
}

function renderFeature() {
  if (!map || !layerGroup || !props.feature) return
  layerGroup.clearLayers()

  routeLayer = L.geoJSON(props.feature, {
    style: {
      color: '#d50818',
      weight: 4.5,
      opacity: 0.94,
    },
  }).addTo(layerGroup)

  const { type, coordinates } = props.feature.geometry || {}
  const lines = type === 'MultiLineString' ? coordinates : [coordinates]
  const start = lines?.[0]?.[0]
  const finish = lines?.at(-1)?.at(-1)

  if (isValidPosition(start) && isValidPosition(finish)) {
    const samePoint = start[0] === finish[0] && start[1] === finish[1]
    if (samePoint) {
      L.circleMarker([start[1], start[0]], {
        radius: 7,
        color: '#ffffff',
        weight: 2.5,
        fillColor: '#19191b',
        fillOpacity: 1,
      })
        .addTo(layerGroup)
        .bindTooltip(props.reconstructed ? '출발·도착 (참고 위치)' : '출발·도착')
    } else {
      L.circleMarker([start[1], start[0]], {
        radius: 7,
        color: '#ffffff',
        weight: 2.5,
        fillColor: '#19191b',
        fillOpacity: 1,
      })
        .addTo(layerGroup)
        .bindTooltip(props.reconstructed ? '출발 (참고 위치)' : '출발')

      L.circleMarker([finish[1], finish[0]], {
        radius: 7,
        color: '#ffffff',
        weight: 2.5,
        fillColor: '#d50818',
        fillOpacity: 1,
      })
        .addTo(layerGroup)
        .bindTooltip(props.reconstructed ? '도착 (참고 위치)' : '도착')
    }
  }

  const featureProps = props.feature.properties || {}
  const turnarounds = []
  if (isValidPosition(featureProps.turnaroundCoordinates)) {
    turnarounds.push({
      coordinates: featureProps.turnaroundCoordinates,
      label: props.reconstructed ? '반환점 (추정 위치)' : '반환점',
    })
  }
  if (Array.isArray(featureProps.turnaroundPoints)) {
    for (const point of featureProps.turnaroundPoints) {
      if (isValidPosition(point?.coordinates)) {
        const defaultLabel = props.reconstructed ? '반환점 (추정 위치)' : '반환점'
        turnarounds.push({
          coordinates: point.coordinates,
          label: typeof point.label === 'string' && point.label.trim() ? point.label.trim() : defaultLabel,
        })
      }
    }
  }

  for (const point of turnarounds) {
    L.circleMarker([point.coordinates[1], point.coordinates[0]], {
      radius: 6.5,
      color: '#ffffff',
      weight: 2,
      fillColor: '#b81120',
      fillOpacity: 1,
    })
      .addTo(layerGroup)
      .bindTooltip(point.label)
  }

  fitCourse()
}

onMounted(() => {
  if (!mapElement.value) return
  map = L.map(mapElement.value, {
    scrollWheelZoom: false,
  })
  layerGroup = L.layerGroup().addTo(map)

  const tiles = L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
    maxZoom: 19,
    attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
  }).addTo(map)

  tiles.on('tileerror', () => {
    tileError.value = true
  })
  tiles.on('loading', () => {
    tileError.value = false
  })

  L.control.scale({ imperial: false, position: 'bottomleft' }).addTo(map)
  renderFeature()
})

watch(
  () => [props.feature, props.reconstructed],
  () => {
    renderFeature()
  },
)

onBeforeUnmount(() => {
  if (map) {
    map.remove()
    map = null
    layerGroup = null
    routeLayer = null
  }
})
</script>

<template>
  <div class="rs-leaflet-wrap">
    <div ref="mapElement" class="rs-leaflet-canvas" aria-label="선택한 종목의 검증된 코스 지도"></div>
    <div class="rs-atlas-north" aria-hidden="true">N<span>↑</span></div>
    <button type="button" class="rs-fit-btn" @click="fitCourse">경로 맞춤</button>
    <p v-if="tileError" class="rs-tile-warning" role="status">
      배경 지도를 일부 불러오지 못했지만 코스 경로는 계속 확인할 수 있습니다.
    </p>
  </div>
</template>

<style scoped>
.rs-leaflet-wrap {
  position: relative;
  width: 100%;
  height: 100%;
}

.rs-leaflet-canvas {
  width: 100%;
  height: 100%;
  background-color: #eeede9;
  background-image:
    repeating-linear-gradient(0deg, transparent 0 39px, rgba(117, 115, 111, 0.14) 39px 40px),
    repeating-linear-gradient(90deg, transparent 0 39px, rgba(117, 115, 111, 0.14) 39px 40px);
}

.rs-atlas-north {
  position: absolute;
  right: 12px;
  top: 12px;
  z-index: 450;
  font-weight: 800;
  font-size: 14px;
  color: #2e2e30;
  text-align: center;
  line-height: 1.05;
  pointer-events: none;
  background: rgba(250, 249, 247, 0.92);
  border: 1px solid #c9c6c1;
  padding: 5px 8px;
}

.rs-atlas-north span {
  display: block;
  font-size: 16px;
}

.rs-fit-btn {
  position: absolute;
  right: 12px;
  bottom: 28px;
  z-index: 450;
  border: 1px solid #c9c6c1;
  background: rgba(250, 249, 247, 0.94);
  color: #19191a;
  font-size: 11px;
  font-weight: 800;
  padding: 4px 8px;
  border-radius: 2px;
}

.rs-fit-btn:hover {
  background: #ffffff;
  border-color: #19191b;
}

.rs-tile-warning {
  position: absolute;
  left: 12px;
  top: 12px;
  z-index: 450;
  margin: 0;
  padding: 5px 8px;
  background: rgba(25, 25, 27, 0.85);
  color: #fff;
  font-size: 11px;
  border-radius: 2px;
}

:deep(.leaflet-bar a),
:deep(.leaflet-control-scale-line) {
  color: #29292c;
}

:deep(.leaflet-container .leaflet-control-attribution),
:deep(.leaflet-control-scale-line) {
  background: rgba(250, 249, 247, 0.9);
}
</style>
