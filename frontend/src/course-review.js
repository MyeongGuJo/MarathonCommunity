import L from 'leaflet'
import 'leaflet/dist/leaflet.css'
import hwaseong from '../../course-data/2026-hwaseong-hyo-marathon-half-reconstructed.geojson?raw'
import jtbc from '../../course-data/2026-jtbc-seoul-marathon-full.geojson?raw'
import daejeon25 from '../../course-data/2026-daejeon-trail-race-25k.geojson?raw'
import daejeon50 from '../../course-data/2026-daejeon-trail-race-50k.geojson?raw'
import cheongwon5 from '../../course-data/2026-cheongwon-daecheongho-marathon-5k-reconstructed.geojson?raw'
import cheongwon10 from '../../course-data/2026-cheongwon-daecheongho-marathon-10k-reconstructed.geojson?raw'
import cheongwonHalf from '../../course-data/2026-cheongwon-daecheongho-marathon-half-reconstructed.geojson?raw'
import gyeongju5 from '../../course-data/2026-gyeongju-cherry-marathon-5k-reconstructed.geojson?raw'
import worklist from '../../course-data/gemini-course-worklist.json'
import './course-review.css'

const courses = [
  {
    title: '2026 화성효마라톤 하프',
    data: hwaseong,
    image: 'https://hscity-marathon.com/2026course/half.jpg',
    landmarks: [
      [[126.9192642, 37.1220299], '휴먼시아 6단지 인근 교차로'],
      [[126.9036757, 37.1267783], '발안2교 인근 · 상신로 진입'],
      [[126.8825976, 37.0770974], '풍무대교 북쪽 반환 추정 위치'],
    ],
  },
  { title: '2026 JTBC 서울마라톤 풀코스', data: jtbc },
  {
    title: '2026 대전 트레일 레이스 25K',
    data: daejeon25,
    image: 'https://cdn.imweb.me/upload/S202505223af215b29cb1f/5011ed69d3887.jpeg',
  },
  {
    title: '2026 대전 트레일 레이스 50K',
    data: daejeon50,
    image: 'https://cdn.imweb.me/upload/S202505223af215b29cb1f/e081bc3a76a13.jpeg',
  },
  { title: '2026 청원생명쌀 대청호마라톤 5K', data: cheongwon5 },
  { title: '2026 청원생명쌀 대청호마라톤 10K', data: cheongwon10 },
  {
    title: '2026 청원생명쌀 대청호마라톤 하프',
    data: cheongwonHalf,
    reviewNote: '청남대 주차장 진입부를 반환점 후보로 사용했습니다. 복원 경로는 하프 기준보다 약 1.54km 길며, 제2주차장 반환선의 정확한 위치는 확인되지 않았습니다.',
  },
  {
    title: '2026 경주벚꽃마라톤 5K',
    data: gyeongju5,
    reviewNote: '경감로를 따라 왕복하며 반환점은 출발점 기준 2.5km로 추정했습니다. 공식 개최일은 4월 4일이며 DB에는 4월 2일로 저장돼 있습니다.',
  },
]

for (const data of Object.values(import.meta.glob('../../course-data/gpxkorea/*.geojson', {
  eager: true, query: '?raw', import: 'default',
}))) {
  const { title, courseId } = JSON.parse(data).properties
  if (courseId) courses.push({ title: `${title} (GPX코리아)`, data })
}

const select = document.querySelector('#course-select')
const candidateStatus = document.querySelector('#candidate-status')
const reviewForm = document.querySelector('#candidate-review')
const reviewResult = reviewForm.elements.namedItem('review-result')
const reviewNotes = document.querySelector('#review-notes')
const reviewFeedback = document.querySelector('#review-feedback')
const catalog = new Map(worklist.queue.map(course => [course.courseId, course]))
const candidateGroups = new Map([
  ['codex-failed', 'Codex 수정 · 실패'],
  ['codex-unreviewed', 'Codex 수정 · 미검사'],
  ['codex-passed', 'Codex 수정 · 통과'],
  ['failed', 'Gemini · 실패'],
  ['', 'Gemini · 미검사'],
  ['passed', 'Gemini · 통과'],
  ['unavailable', '데이터 없음'],
].map(([result, label]) => {
  const group = document.createElement('optgroup')
  group.label = label
  return [result, group]
}))
const rejected = []

for (const [file, data] of Object.entries(import.meta.glob('../../course-data/incoming/gemini/*.geojson', {
  eager: true, query: '?raw', import: 'default',
}))) {
  const filename = file.split('/').at(-1)
  try {
    const feature = JSON.parse(data.replace(/^\uFEFF/, ''))
    const { geometry, properties } = feature
    const revisedByCodex = properties?.revisedBy === 'codex'
    const lines = geometry?.type === 'MultiLineString' ? geometry.coordinates : [geometry?.coordinates]
    const unavailable = feature.type === 'Feature' && geometry === null && properties?.courseDataStatus === 'unavailable'
    if (!unavailable && (feature.type !== 'Feature' || !['LineString', 'MultiLineString'].includes(geometry?.type)
      || !Array.isArray(lines) || !lines.length || !lines.every(line => Array.isArray(line)
        && line.length >= 2 && line.every(isPosition)))) {
      throw new Error('경로 좌표를 확인할 수 없습니다.')
    }
    const matched = catalog.get(Number(properties?.courseId))
    const isMatch = matched && Number(properties.marathonId) === matched.marathonId
      && properties.externalId === matched.externalId && properties.eventDate === matched.eventDate
    const reviewNote = [
      isMatch ? 'DB 목록의 대회·종목·날짜가 일치합니다.' : '대회·종목 ID 또는 개최일을 확인해 주세요.',
      properties?.reviewNote,
    ].filter(Boolean).join(' ')
    const title = matched ? `${matched.title} ${matched.course}` : filename
    const geminiReviewKey = `marathoner.course-review:${filename}`
    const reviewKey = revisedByCodex ? `marathoner.course-review:codex:${filename}` : geminiReviewKey
    const option = new Option(unavailable ? title : reviewLabel(title, loadReview(reviewKey).result), String(courses.length))
    courses.push({ title, data: JSON.stringify(feature), candidate: true, unavailable, revisedByCodex, reviewNote, reviewKey, geminiReviewKey, option, filename })
  } catch {
    rejected.push(filename)
  }
}

function isPosition(point) {
  return Array.isArray(point) && Number.isFinite(point[0]) && Number.isFinite(point[1])
    && Math.abs(point[0]) <= 180 && Math.abs(point[1]) <= 90
}

function loadReview(key) {
  if (!key) return {}
  try {
    return JSON.parse(localStorage.getItem(key)) || {}
  } catch {
    return {}
  }
}

function resultLabel(result) {
  return result === 'passed' ? '통과' : result === 'failed' ? '실패' : '미검사'
}

function reviewLabel(title, result) {
  return `[${resultLabel(result)}] ${title}`
}

function webUrl(value) {
  if (typeof value !== 'string') return ''
  try {
    const url = new URL(value)
    return ['http:', 'https:'].includes(url.protocol) ? url.href : ''
  } catch {
    return ''
  }
}

if (rejected.length) {
  candidateStatus.textContent = `읽을 수 없는 Gemini GeoJSON ${rejected.length}개 · ${rejected.join(', ')}`
  candidateStatus.hidden = false
}
const status = document.querySelector('#map-status')
const reference = document.querySelector('#course-reference')
const image = document.querySelector('#course-image')
const webReference = document.querySelector('#course-web-reference')
const sourceFrame = document.querySelector('#course-source-frame')
const map = L.map('course-map', { scrollWheelZoom: false })
const layers = L.layerGroup().addTo(map)
let path

const tiles = L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
  maxZoom: 19,
  attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
}).addTo(map)
tiles.on('tileerror', () => {
  status.textContent = '일부 배경 지도를 불러오지 못했습니다. 코스 경로는 계속 볼 수 있습니다.'
  status.hidden = false
})
tiles.on('loading', () => { status.hidden = true })

function fitCourse() {
  if (path) map.fitBounds(path.getBounds(), { padding: [26, 26], maxZoom: 19, animate: false })
}

function showCourse() {
  const { title, data, image: configuredImage, landmarks = [], reviewNote, candidate, reviewKey, geminiReviewKey, unavailable, revisedByCodex } = courses[Number(select.value)]
  const review = loadReview(reviewKey)
  const history = document.querySelector('#gemini-review-history')
  const geminiReview = loadReview(geminiReviewKey)
  history.hidden = !revisedByCodex && !unavailable
  history.open = false
  document.querySelector('#gemini-review-record').textContent = [resultLabel(geminiReview.result), geminiReview.notes].filter(Boolean).join(' · ')
  document.querySelector('#review-result-label').textContent = revisedByCodex ? 'Codex 수정본 검사 결과' : 'Gemini 검사 결과'
  reviewForm.hidden = !candidate || unavailable
  reviewResult.value = ['failed', 'passed'].includes(review.result) ? review.result : ''
  reviewNotes.value = review.notes || ''
  reviewFeedback.textContent = ''
  const course = JSON.parse(data)
  const { trackLengthKm, advertisedDistanceKm, source, sourceType, referenceImage, turnaroundCoordinates, turnaroundPoints } = course.properties || {}
  const sourceUrl = webUrl(source)
  const imageUrl = webUrl(configuredImage || referenceImage)
    || (candidate && /\.(?:jpe?g|png|webp|gif)(?:[?#]|$)/i.test(sourceUrl) ? sourceUrl : '')
  const reconstructed = sourceType === 'illustration-reconstruction'
  const fromGpxKorea = sourceType === 'gpxkorea-reconstruction'
  const origin = unavailable ? '데이터 없음' : fromGpxKorea ? 'GPX코리아 참고 경로' : candidate ? '검토 대기' : reconstructed ? '공식 안내도 기반 참고 경로' : '주최 측 공개 GPX'
  const length = Number.isFinite(trackLengthKm) ? ` · 경로 ${trackLengthKm.toFixed(2)} km` : ''
  document.querySelector('#course-length').textContent = origin + length
  document.querySelector('#course-gap').textContent = reviewNote || course.properties.reviewNote || (fromGpxKorea
    ? '출처 GPX코리아 · © OpenStreetMap contributors · ODbL'
    : reconstructed
    ? `하프 기준 거리보다 ${(advertisedDistanceKm - trackLengthKm).toFixed(2)} km 짧습니다. 경기장 내부 동선과 정확한 출발·도착·반환 위치는 확인되지 않았습니다.`
    : '')
  const sourceLink = document.querySelector('#course-source')
  sourceLink.hidden = !sourceUrl
  if (sourceUrl) sourceLink.href = sourceUrl
  else sourceLink.removeAttribute('href')
  reference.hidden = !imageUrl
  const showSourcePage = !imageUrl && Boolean(sourceUrl)
  webReference.hidden = !showSourcePage
  if (showSourcePage) {
    if (sourceFrame.getAttribute('src') !== sourceUrl) sourceFrame.src = sourceUrl
  } else {
    sourceFrame.removeAttribute('src')
  }
  if (imageUrl) {
    image.src = imageUrl
    image.alt = `${title} 공식 코스 안내도`
  } else {
    image.removeAttribute('src')
  }

  layers.clearLayers()
  fitButton.disabled = Boolean(unavailable)
  if (unavailable) {
    path = null
    map.setView([36.4, 127.8], 7, { animate: false })
    return
  }
  path = L.geoJSON(course, { style: { color: '#a42138', weight: 5, opacity: 0.92 } })
  fitCourse()
  path.addTo(layers)
  const { type, coordinates } = course.geometry
  const lines = type === 'MultiLineString' ? coordinates : [coordinates]
  const start = lines[0][0]
  const finish = lines.at(-1).at(-1)
  const samePoint = start[0] === finish[0] && start[1] === finish[1]
  const endpoints = samePoint
    ? [[start, reconstructed ? '출발·도착 추정 위치' : '출발·도착']]
    : [[start, '출발'], [finish, '도착']]
  const turnaround = isPosition(turnaroundCoordinates) ? [[turnaroundCoordinates, '반환 추정 위치']] : []
  if (Array.isArray(turnaroundPoints)) {
    for (const point of turnaroundPoints) {
      if (isPosition(point?.coordinates)) turnaround.push([point.coordinates, '반환 추정 위치'])
    }
  }
  for (const [[longitude, latitude], label] of [...endpoints, ...landmarks, ...turnaround]) {
    L.circleMarker([latitude, longitude], {
      radius: 7, color: '#fff', weight: 2, fillColor: '#123b42', fillOpacity: 1,
    }).addTo(layers).bindTooltip(label)
  }
}

const courseNameOrder = new Intl.Collator('ko', { numeric: true })
const sortedCourses = courses.map((course, index) => ({
  ...course,
  index,
  sortTitle: course.title.replace(/^\d{4}\s+/, ''),
})).sort((a, b) =>
  courseNameOrder.compare(a.sortTitle, b.sortTitle) || courseNameOrder.compare(a.title, b.title)
)
for (const { title, candidate, index } of sortedCourses) {
  if (!candidate) select.add(new Option(title, String(index)))
}

function refreshCandidateGroups() {
  const selected = select.value
  for (const group of candidateGroups.values()) group.replaceChildren()
  for (const { candidate, option, reviewKey, unavailable, revisedByCodex } of sortedCourses) {
    if (!candidate) continue
    let groupKey = loadReview(reviewKey).result
    if (unavailable) groupKey = 'unavailable'
    else if (revisedByCodex) {
      groupKey = ['failed', 'passed'].includes(groupKey) ? `codex-${groupKey}` : 'codex-unreviewed'
    }
    const group = candidateGroups.get(groupKey) || candidateGroups.get('')
    group.append(option)
  }
  for (const group of candidateGroups.values()) {
    if (group.children.length) select.append(group)
    else group.remove()
  }
  select.value = selected
}
refreshCandidateGroups()
select.addEventListener('change', showCourse)
reviewForm.addEventListener('submit', event => {
  event.preventDefault()
  const { reviewKey, title, option } = courses[Number(select.value)]
  if (!reviewKey) return
  const result = reviewResult.value
  try {
    localStorage.setItem(reviewKey, JSON.stringify({ result, notes: reviewNotes.value }))
    option.text = reviewLabel(title, result)
    refreshCandidateGroups()
    reviewFeedback.textContent = '저장했습니다.'
  } catch {
    reviewFeedback.textContent = '브라우저에 저장하지 못했습니다.'
  }
})

function reviewData(reviewKey) {
  const { result, notes } = loadReview(reviewKey)
  return {
    result: ['passed', 'failed'].includes(result) ? result : 'unreviewed',
    feedback: typeof notes === 'string' ? notes : '',
  }
}

function savedReviews() {
  return courses.filter(course => course.candidate).map(({ reviewKey, geminiReviewKey, filename, title, data, unavailable, revisedByCodex }) => {
    const review = reviewData(reviewKey)
    const { courseId, eventDate, source } = JSON.parse(data).properties || {}
    return {
      file: `course-data/incoming/gemini/${filename}`,
      title, courseId, eventDate, source,
      ...review,
      result: unavailable ? 'unavailable' : review.result,
      reviewedVersion: revisedByCodex ? 'codex' : 'gemini',
      ...(revisedByCodex && { geminiReview: reviewData(geminiReviewKey) }),
    }
  })
}

function downloadJson(filename, payload) {
  const url = URL.createObjectURL(new Blob([JSON.stringify(payload, null, 2)], { type: 'application/json' }))
  const link = document.createElement('a')
  link.href = url
  link.download = filename
  link.click()
  setTimeout(() => URL.revokeObjectURL(url), 1000)
}

document.querySelector('#export-all-reviews').addEventListener('click', () => {
  const reviews = savedReviews()
  downloadJson('gemini-course-reviews.json', { courses: reviews })
  document.querySelector('#export-all-feedback').textContent = `코스 ${reviews.length}개의 검사 상태와 의견을 내보냈습니다.`
})

document.querySelector('#export-review').addEventListener('click', () => {
  const coursesToFix = savedReviews()
    .filter(review => review.reviewedVersion === 'gemini' && review.result === 'failed' && review.feedback.trim())
  if (!coursesToFix.length) {
    reviewFeedback.textContent = '실패로 표시하고 의견을 적은 뒤 저장해 주세요.'
    return
  }
  const request = {
    instruction: '아래 파일만 검사 의견과 출처를 대조해 수정하세요. 수정한 GeoJSON과 변경 내역을 제출하고 다시 검사를 기다리세요.',
    courses: coursesToFix,
  }
  downloadJson('gemini-course-fixes.json', request)
  reviewFeedback.textContent = `수정 요청 ${coursesToFix.length}개를 내보냈습니다.`
})
const fitButton = document.querySelector('#fit-course')
fitButton.addEventListener('click', fitCourse)
showCourse()
