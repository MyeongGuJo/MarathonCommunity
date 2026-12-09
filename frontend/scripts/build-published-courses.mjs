import { mkdir, readFile, readdir, rm, writeFile } from 'node:fs/promises'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const scriptDir = path.dirname(fileURLToPath(import.meta.url))
const frontendDir = path.resolve(scriptDir, '..')
const repoRoot = path.resolve(frontendDir, '..')

export const DEFAULT_REVIEW_JSON_PATH = path.join(repoRoot, 'course-data', 'gemini-course-reviews.json')
export const DEFAULT_WORKLIST_PATH = path.join(repoRoot, 'course-data', 'gemini-course-worklist.json')
export const DEFAULT_OUTPUT_DIR = path.join(frontendDir, 'public', 'courses')

export function isValidPosition(point) {
  return Array.isArray(point)
    && Number.isFinite(point[0])
    && Number.isFinite(point[1])
    && Math.abs(point[0]) <= 180
    && Math.abs(point[1]) <= 90
}

export function isValidRouteFeature(feature) {
  if (!feature || feature.type !== 'Feature' || !feature.geometry) return false
  if (feature.properties?.courseDataStatus === 'unavailable') return false
  const { type, coordinates } = feature.geometry
  if (type !== 'LineString' && type !== 'MultiLineString') return false
  const lines = type === 'MultiLineString' ? coordinates : [coordinates]
  return Array.isArray(lines)
    && lines.length > 0
    && lines.every((line) => Array.isArray(line) && line.length >= 2 && line.every(isValidPosition))
}

export function extractYear(dateString) {
  if (typeof dateString !== 'string') return null
  const match = dateString.trim().match(/^(\d{4})/)
  return match ? match[1] : null
}

export function isHttpUrl(value) {
  if (typeof value !== 'string' || !value.trim()) return false
  try {
    const url = new URL(value.trim())
    return url.protocol === 'http:' || url.protocol === 'https:'
  } catch {
    return false
  }
}

/**
 * 개별 GeoJSON feature와 (선택적) 검증 결과·작업 목록을 대조해 공개 메타데이터를 계산한다.
 * - includeUnverified=false(--passed-only): 최종 파일 버전이 passed인 경우만 허용
 * - includeUnverified=true(기본값): 좌표·종목·대회·연도가 유효한 모든 GeoJSON을 반영하고
 *   최종 파일 버전과 일치하는 검증 상태(passed/failed/unreviewed/curated)를 기록한다.
 */
export function evaluatePublishCandidate({
  reviewEntry = null,
  feature,
  worklistEntry = null,
  includeUnverified = true,
  defaultStatus = 'unreviewed',
}) {
  if (!isValidRouteFeature(feature)) {
    return { eligible: false, reason: 'invalid-geometry' }
  }

  const props = feature.properties || {}
  const fileVersion = props.revisedBy === 'codex' ? 'codex' : 'gemini'

  // Codex 수정본에 Gemini 이전 판정을 적용하지 않는다.
  const reviewVersionMatches = Boolean(reviewEntry)
    && (reviewEntry.reviewedVersion || 'gemini') === fileVersion
  const effectiveStatus = reviewVersionMatches
    ? (['passed', 'failed', 'unreviewed'].includes(reviewEntry.result) ? reviewEntry.result : 'unreviewed')
    : defaultStatus

  if (!includeUnverified) {
    if (!reviewEntry || reviewEntry.result !== 'passed') {
      return { eligible: false, reason: 'not-passed' }
    }
    if (!reviewVersionMatches) {
      return { eligible: false, reason: 'version-mismatch' }
    }
  }

  const courseId = Number(props.courseId)
  if (!Number.isInteger(courseId) || courseId <= 0) {
    return { eligible: false, reason: 'invalid-course-id' }
  }
  if (reviewEntry?.courseId != null && Number(reviewEntry.courseId) !== courseId) {
    return { eligible: false, reason: 'review-course-id-mismatch' }
  }

  const marathonId = Number(props.marathonId)
  if (!Number.isInteger(marathonId) || marathonId <= 0) {
    return { eligible: false, reason: 'invalid-marathon-id' }
  }

  const featureYear = extractYear(props.eventDate)
  if (!featureYear) {
    return { eligible: false, reason: 'missing-event-date' }
  }

  if (worklistEntry) {
    if (Number(worklistEntry.courseId) !== courseId) {
      return { eligible: false, reason: 'worklist-course-id-mismatch' }
    }
    if (Number(worklistEntry.marathonId) !== marathonId) {
      return { eligible: false, reason: 'marathon-id-mismatch' }
    }
    if (props.externalId && worklistEntry.externalId && props.externalId !== worklistEntry.externalId) {
      return { eligible: false, reason: 'external-id-mismatch' }
    }
    const worklistYear = extractYear(worklistEntry.eventDate)
    if (worklistYear && (featureYear !== worklistYear || props.eventDate !== worklistEntry.eventDate)) {
      return { eligible: false, reason: 'event-date-mismatch' }
    }
  } else if (!includeUnverified) {
    return { eligible: false, reason: 'missing-worklist-match' }
  }

  const sourceType = typeof props.sourceType === 'string' ? props.sourceType : ''
  const reconstructed = sourceType.includes('reconstruction') || props.isOfficialTrack === false

  return {
    eligible: true,
    entry: {
      courseId,
      marathonId,
      externalId: typeof props.externalId === 'string' && props.externalId.trim() ? props.externalId.trim() : null,
      eventDate: props.eventDate,
      eventYear: featureYear,
      reviewedVersion: fileVersion,
      reviewStatus: effectiveStatus,
      source: isHttpUrl(props.source) ? props.source.trim() : null,
      sourceType: sourceType || null,
      reconstructed,
      trackLengthKm: Number.isFinite(props.trackLengthKm) ? props.trackLengthKm : null,
      advertisedDistanceKm: Number.isFinite(props.advertisedDistanceKm) ? props.advertisedDistanceKm : null,
      reviewNote: typeof props.reviewNote === 'string' && props.reviewNote.trim() ? props.reviewNote.trim() : null,
      geojsonUrl: `/courses/geojson/${courseId}.geojson`,
    },
  }
}

async function readJsonSafe(filePath) {
  try {
    const raw = await readFile(filePath, 'utf8')
    return JSON.parse(raw.replace(/^\uFEFF/, ''))
  } catch (error) {
    if (error && error.code === 'ENOENT') return null
    return null
  }
}

async function listGeoJsonFiles(dirPath) {
  try {
    const entries = await readdir(dirPath, { withFileTypes: true })
    return entries
      .filter((entry) => entry.isFile() && entry.name.endsWith('.geojson'))
      .map((entry) => path.join(dirPath, entry.name))
      .sort()
  } catch {
    return []
  }
}

export async function buildPublishedCourses({
  reviewJsonPath = DEFAULT_REVIEW_JSON_PATH,
  worklistPath = DEFAULT_WORKLIST_PATH,
  outputDir = DEFAULT_OUTPUT_DIR,
  rootDir = repoRoot,
  includeUnverified = true,
} = {}) {
  const geojsonDir = path.join(outputDir, 'geojson')
  await mkdir(geojsonDir, { recursive: true })

  const existingFiles = await readdir(geojsonDir)
  await Promise.all(
    existingFiles
      .filter((name) => name.endsWith('.geojson'))
      .map((name) => rm(path.join(geojsonDir, name), { force: true })),
  )

  const reviewPayload = await readJsonSafe(reviewJsonPath)
  const worklistPayload = await readJsonSafe(worklistPath)
  const worklistMap = new Map(
    (worklistPayload?.queue || []).map((item) => [Number(item.courseId), item]),
  )

  const reviewByFile = new Map()
  if (reviewPayload && Array.isArray(reviewPayload.courses)) {
    for (const item of reviewPayload.courses) {
      if (typeof item?.file === 'string' && item.file.trim()) {
        const normalized = path.normalize(item.file.trim()).replace(/\\/g, '/')
        reviewByFile.set(normalized, item)
      }
    }
  }

  const publishedCourses = {}
  const selectedFeatures = new Map()
  const skipped = {}

  const courseDataDir = path.join(rootDir, 'course-data')
  // 낮은 우선순위 -> 높은 우선순위 순으로 처리 (같은 courseId는 뒤의 소스가 우선)
  const sources = [
    { files: await listGeoJsonFiles(path.join(courseDataDir, 'incoming', 'gemini')), defaultStatus: 'unreviewed', useReview: true },
    ...(includeUnverified
      ? [
          { files: await listGeoJsonFiles(path.join(courseDataDir, 'gpxkorea')), defaultStatus: 'curated', useReview: false },
          { files: await listGeoJsonFiles(courseDataDir), defaultStatus: 'curated', useReview: false },
        ]
      : []),
  ]

  // --passed-only 모드에서 reviewJson이 없으면 빈 목록을 생성
  if (!includeUnverified && (!reviewPayload || !Array.isArray(reviewPayload.courses))) {
    const manifestPath = path.join(outputDir, 'published-courses.json')
    const emptyManifest = {
      mode: 'passed-only',
      sourceReviewFile: null,
      publishedCount: 0,
      courses: {},
    }
    await writeFile(manifestPath, `${JSON.stringify(emptyManifest, null, 2)}\n`, 'utf8')
    return {
      foundReviewFile: false,
      publishedCount: 0,
      skipped: {},
      manifestPath,
    }
  }

  for (const source of sources) {
    for (const filePath of source.files) {
      const feature = await readJsonSafe(filePath)
      if (!feature) {
        skipped['invalid-json'] = (skipped['invalid-json'] || 0) + 1
        continue
      }

      const relativeKey = path.relative(rootDir, filePath).replace(/\\/g, '/')
      const reviewEntry = source.useReview ? (reviewByFile.get(relativeKey) || null) : null
      const worklistEntry = worklistMap.get(Number(feature.properties?.courseId)) || null

      const evaluation = evaluatePublishCandidate({
        reviewEntry,
        feature,
        worklistEntry,
        includeUnverified,
        defaultStatus: source.defaultStatus,
      })

      if (!evaluation.eligible) {
        skipped[evaluation.reason] = (skipped[evaluation.reason] || 0) + 1
        continue
      }

      const { entry } = evaluation
      publishedCourses[String(entry.courseId)] = entry
      selectedFeatures.set(entry.courseId, feature)
    }
  }

  await Promise.all(
    Array.from(selectedFeatures.entries()).map(([courseId, feature]) =>
      writeFile(path.join(geojsonDir, `${courseId}.geojson`), `${JSON.stringify(feature)}\n`, 'utf8'),
    ),
  )

  const manifestPath = path.join(outputDir, 'published-courses.json')
  const manifest = {
    mode: includeUnverified ? 'all-valid' : 'passed-only',
    sourceReviewFile: reviewPayload ? path.relative(rootDir, reviewJsonPath).replace(/\\/g, '/') : null,
    publishedCount: Object.keys(publishedCourses).length,
    courses: publishedCourses,
  }
  await writeFile(manifestPath, `${JSON.stringify(manifest, null, 2)}\n`, 'utf8')

  return {
    foundReviewFile: Boolean(reviewPayload),
    publishedCount: manifest.publishedCount,
    skipped,
    manifestPath,
  }
}

const isDirectExecution = process.argv[1]
  && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)

if (isDirectExecution) {
  const args = process.argv.slice(2)
  const passedOnly = args.includes('--passed-only')
  const pathArg = args.find((arg) => !arg.startsWith('--'))
  const customReviewPath = pathArg ? path.resolve(pathArg) : DEFAULT_REVIEW_JSON_PATH
  const result = await buildPublishedCourses({
    reviewJsonPath: customReviewPath,
    includeUnverified: !passedOnly,
  })
  console.log(
    `[courses] 모드=${passedOnly ? 'passed-only' : 'all-valid'} · 반영 ${result.publishedCount}건 · 제외=${JSON.stringify(result.skipped)}`,
  )
}
