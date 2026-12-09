import test from 'node:test'
import assert from 'node:assert/strict'
import { mkdir, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises'
import os from 'node:os'
import path from 'node:path'
import { buildPublishedCourses, evaluatePublishCandidate } from './build-published-courses.mjs'

const validWorklistEntry = {
  courseId: 6,
  marathonId: 3,
  externalId: '2026-hwaseong-hyo-marathon',
  eventDate: '2026-05-05',
}

function makeFeature(propertyOverrides = {}, geometryOverride) {
  return {
    type: 'Feature',
    properties: {
      courseId: 6,
      marathonId: 3,
      externalId: '2026-hwaseong-hyo-marathon',
      eventDate: '2026-05-05',
      source: 'https://hscity-marathon.com/2026course/half.jpg',
      sourceType: 'illustration-reconstruction',
      trackLengthKm: 19.86,
      advertisedDistanceKm: 21.1,
      ...propertyOverrides,
    },
    geometry: geometryOverride !== undefined
      ? geometryOverride
      : {
          type: 'LineString',
          coordinates: [
            [126.9247, 37.1375],
            [126.91, 37.12],
          ],
        },
  }
}

test('Codex 수정본에는 Gemini 이전 passed 판정을 적용하지 않는다', () => {
  const strictResult = evaluatePublishCandidate({
    reviewEntry: { courseId: 6, result: 'passed', reviewedVersion: 'gemini' },
    feature: makeFeature({ revisedBy: 'codex' }),
    worklistEntry: validWorklistEntry,
    includeUnverified: false,
  })
  assert.equal(strictResult.eligible, false)
  assert.equal(strictResult.reason, 'version-mismatch')

  const allValidResult = evaluatePublishCandidate({
    reviewEntry: { courseId: 6, result: 'passed', reviewedVersion: 'gemini' },
    feature: makeFeature({ revisedBy: 'codex' }),
    worklistEntry: validWorklistEntry,
    includeUnverified: true,
  })
  assert.equal(allValidResult.eligible, true)
  assert.equal(allValidResult.entry.reviewStatus, 'unreviewed')
})

test('기본 모드에서는 미검증 유효 GeoJSON도 반영하며 상태를 unreviewed로 기록한다', () => {
  const result = evaluatePublishCandidate({
    reviewEntry: { courseId: 6, result: 'unreviewed', reviewedVersion: 'gemini' },
    feature: makeFeature(),
    worklistEntry: validWorklistEntry,
    includeUnverified: true,
  })

  assert.equal(result.eligible, true)
  assert.equal(result.entry.reviewStatus, 'unreviewed')
  assert.equal(result.entry.geojsonUrl, '/courses/geojson/6.geojson')
})

test('좌표가 없는 unavailable 항목은 어떤 모드에서도 공개하지 않는다', () => {
  const result = evaluatePublishCandidate({
    reviewEntry: { courseId: 6, result: 'unavailable', reviewedVersion: 'gemini' },
    feature: makeFeature({ courseDataStatus: 'unavailable' }, null),
    worklistEntry: validWorklistEntry,
    includeUnverified: true,
  })

  assert.equal(result.eligible, false)
  assert.equal(result.reason, 'invalid-geometry')
})

test('대회 ID나 개최 연도가 다르면 반영하지 않는다', () => {
  const wrongYear = evaluatePublishCandidate({
    reviewEntry: { courseId: 6, result: 'passed', reviewedVersion: 'gemini' },
    feature: makeFeature({ eventDate: '2025-05-05' }),
    worklistEntry: validWorklistEntry,
    includeUnverified: true,
  })
  assert.equal(wrongYear.eligible, false)
  assert.equal(wrongYear.reason, 'event-date-mismatch')

  const wrongMarathon = evaluatePublishCandidate({
    reviewEntry: { courseId: 6, result: 'passed', reviewedVersion: 'gemini' },
    feature: makeFeature({ marathonId: 999 }),
    worklistEntry: validWorklistEntry,
    includeUnverified: true,
  })
  assert.equal(wrongMarathon.eligible, false)
  assert.equal(wrongMarathon.reason, 'marathon-id-mismatch')
})

test('같은 courseId가 있으면 course-data 루트 파일이 incoming보다 우선한다', async () => {
  const tempDir = await mkdtemp(path.join(os.tmpdir(), 'runchelin-courses-'))
  try {
    const incomingDir = path.join(tempDir, 'course-data', 'incoming', 'gemini')
    await mkdir(incomingDir, { recursive: true })

    await writeFile(
      path.join(incomingDir, 'hwaseong-half.geojson'),
      JSON.stringify(makeFeature({ trackLengthKm: 18.0 })),
      'utf8',
    )
    await writeFile(
      path.join(tempDir, 'course-data', '2026-hwaseong-hyo-marathon-half-reconstructed.geojson'),
      JSON.stringify(makeFeature({ trackLengthKm: 19.86 })),
      'utf8',
    )
    const worklistPath = path.join(tempDir, 'course-data', 'gemini-course-worklist.json')
    await writeFile(worklistPath, JSON.stringify({ queue: [validWorklistEntry] }), 'utf8')

    const outDir = path.join(tempDir, 'out')
    const result = await buildPublishedCourses({
      reviewJsonPath: path.join(tempDir, 'course-data', 'gemini-course-reviews.json'),
      worklistPath,
      outputDir: outDir,
      rootDir: tempDir,
      includeUnverified: true,
    })

    assert.equal(result.publishedCount, 1)
    const manifest = JSON.parse(await readFile(path.join(outDir, 'published-courses.json'), 'utf8'))
    assert.equal(manifest.courses['6'].trackLengthKm, 19.86)
    assert.equal(manifest.courses['6'].reviewStatus, 'curated')
  } finally {
    await rm(tempDir, { recursive: true, force: true })
  }
})
