let catalogPromise = null
const geoJsonCache = new Map()

function extractYear(value) {
  if (typeof value !== 'string') return ''
  const match = value.trim().match(/^(\d{4})/)
  return match ? match[1] : ''
}

function isValidPosition(point) {
  return Array.isArray(point)
    && Number.isFinite(point[0])
    && Number.isFinite(point[1])
    && Math.abs(point[0]) <= 180
    && Math.abs(point[1]) <= 90
}

export function isValidCourseGeoJson(feature) {
  if (!feature || feature.type !== 'Feature' || !feature.geometry) return false
  if (feature.properties?.courseDataStatus === 'unavailable') return false
  const { type, coordinates } = feature.geometry
  if (type !== 'LineString' && type !== 'MultiLineString') return false
  const lines = type === 'MultiLineString' ? coordinates : [coordinates]
  return Array.isArray(lines)
    && lines.length > 0
    && lines.every((line) => Array.isArray(line) && line.length >= 2 && line.every(isValidPosition))
}

/**
 * 공개 통과된 종목 코스 매니페스트(/courses/published-courses.json)를 1회 조회·캐시한다.
 * 일반 상세 페이지에서는 이 매니페스트를 통해 선택한 종목의 공개 GeoJSON 1건만 온디맨드로 불러온다.
 */
export async function loadPublishedCourseCatalog() {
  if (!catalogPromise) {
    catalogPromise = fetch('/courses/published-courses.json', { cache: 'no-store' })
      .then((response) => (response.ok ? response.json() : { courses: {} }))
      .then((data) => (data && typeof data.courses === 'object' && data.courses !== null ? data.courses : {}))
      .catch(() => ({}))
  }
  return catalogPromise
}

/**
 * DB 종목 ID 기준으로 대회 ID, externalId, 개최 연도까지 대조해 일치하는 공개 코스 메타데이터만 반환한다.
 */
export function matchPublishedCourse(catalog, marathon, course) {
  if (!catalog || !marathon || !course || course.courseId == null) return null
  const entry = catalog[String(course.courseId)]
  if (!entry || !entry.geojsonUrl) return null

  if (Number(entry.courseId) !== Number(course.courseId)) return null
  if (Number(entry.marathonId) !== Number(marathon.marathonId)) return null
  if (marathon.externalId && entry.externalId && entry.externalId !== marathon.externalId) return null

  const marathonYear = extractYear(marathon.startDate || marathon.endDate)
  const courseYear = entry.eventYear || extractYear(entry.eventDate)
  if (marathonYear && courseYear && marathonYear !== courseYear) return null

  return entry
}

export async function fetchPublishedCourseGeoJson(geojsonUrl) {
  if (!geojsonUrl) return null
  if (geoJsonCache.has(geojsonUrl)) {
    return geoJsonCache.get(geojsonUrl)
  }
  const response = await fetch(geojsonUrl, { cache: 'no-store' })
  if (!response.ok) {
    throw new Error(`코스 GeoJSON을 불러오지 못했습니다. (${response.status})`)
  }
  const feature = await response.json()
  if (!isValidCourseGeoJson(feature)) {
    throw new Error('유효한 코스 경로 좌표를 찾을 수 없습니다.')
  }
  geoJsonCache.set(geojsonUrl, feature)
  return feature
}
