<script setup>
import { statusDisplay, useTodayKst } from '../services/raceStatus'
import { computed, onBeforeUnmount, ref, watch } from 'vue'
import { RouterLink, useRoute } from 'vue-router'
import MarathonCourseMap from '../components/MarathonCourseMap.vue'
import EditionReviewCard from '../components/EditionReviewCard.vue'
import MarathonReviewSummary from '../components/MarathonReviewSummary.vue'
import CalendarButton from '../components/CalendarButton.vue'
import MarathonVerificationBox from '../components/MarathonVerificationBox.vue'
import VerifiedBadge from '../components/VerifiedBadge.vue'
import AuthorVerificationLink from '../components/AuthorVerificationLink.vue'
import { marathonDetailRequest, marathonReviewsRequest } from '../services/api'
import {
  fetchPublishedCourseGeoJson,
  loadPublishedCourseCatalog,
  matchPublishedCourse,
} from '../services/publishedCourses'

import { reviewTarget, reviewWriteRoute } from '../services/reviewRating'

const route = useRoute()

const marathon = ref(null)
const editionTimeline = computed(() => {
  const race = marathon.value
  if (!race?.editionYear) return []
  const editions = race.editions ?? [
    race.previousEdition,
    { marathonId: race.marathonId, year: race.editionYear },
    race.nextEdition,
  ]
  return editions.filter(Boolean).sort((a, b) => a.year - b.year)
})
function revealCurrentYear(node) {
  if (!node) return
  const timeline = node.parentElement
  if (timeline.scrollWidth > timeline.clientWidth) {
    timeline.scrollLeft = node.offsetLeft - (timeline.clientWidth - node.offsetWidth) / 2
  }
}

const finished = computed(() => marathon.value?.status === 'FINISHED')
const target = computed(() => reviewTarget(marathon.value))
const selectedCourseId = ref(null)
const loading = ref(true)
const notFound = ref(false)
const errorMessage = ref('')
const previousTitle = document.title

const publishedCatalog = ref({})
const courseFeature = ref(null)
const courseLoading = ref(false)
const courseLoadError = ref('')
let courseRequestSeq = 0

const AI_SUMMARY_MIN_REVIEWS = 4
const reviewsTotalCount = ref(0)
const previewReviews = ref([])
const reviewsLoading = ref(false)
const reviewsError = ref('')
let reviewRequestSeq = 0

const today = useTodayKst()
const status = computed(() => statusDisplay(marathon.value?.status))

function parseIsoDate(value) {
  if (!value || typeof value !== 'string') return null
  const match = value.match(/^(\d{4})-(\d{2})-(\d{2})/)
  if (!match) return null
  const date = new Date(Number(match[1]), Number(match[2]) - 1, Number(match[3]))
  return Number.isNaN(date.getTime()) ? null : date
}

function formatKoreanDate(value, includeYear = false) {
  const date = parseIsoDate(value)
  if (!date) return ''
  const weekdays = ['일요일', '월요일', '화요일', '수요일', '목요일', '금요일', '토요일']
  const yearPart = includeYear ? `${date.getFullYear()}년 ` : ''
  return `${yearPart}${date.getMonth() + 1}월 ${date.getDate()}일 ${weekdays[date.getDay()]}`
}

function formatShortDate(value) {
  const date = parseIsoDate(value)
  if (!date) return ''
  return `${date.getFullYear()}.${String(date.getMonth() + 1).padStart(2, '0')}.${String(date.getDate()).padStart(2, '0')}`
}

function formatTime(value) {
  if (!value || typeof value !== 'string') return ''
  const match = value.match(/^(\d{2}):(\d{2})/)
  return match ? `${match[1]}:${match[2]}` : value
}

function isExternalHttpUrl(value) {
  if (!value) return false
  try {
    const url = new URL(value)
    return url.protocol === 'http:' || url.protocol === 'https:'
  } catch {
    return false
  }
}

const raceYear = computed(() => {
  if (marathon.value?.editionYear) return String(marathon.value.editionYear)
  const start = marathon.value?.startDate
  if (!start || typeof start !== 'string') return ''
  const match = start.match(/^(\d{4})/)
  return match ? match[1] : ''
})

const raceDateKicker = computed(() => {
  const date = parseIsoDate(marathon.value?.startDate)
  if (!date) return raceYear.value || 'Race Guide'
  return `${date.getFullYear()}. ${String(date.getMonth() + 1).padStart(2, '0')}.${String(date.getDate()).padStart(2, '0')}`
})

const displayTitle = computed(() => {
  const name = marathon.value?.name?.trim() || ''
  if (!name) return ''
  if (raceYear.value && name.startsWith(`${raceYear.value} `)) {
    return name.slice(raceYear.value.length + 1).trim()
  }
  return name
})

const runningMeta = computed(() => {
  if (!marathon.value) return ''
  const parts = []
  if (marathon.value.region) parts.push(marathon.value.region)
  if (marathon.value.type && marathon.value.type !== 'ETC') parts.push(marathon.value.type)
  return parts.join(' · ') || '마라톤 대회'
})

const eventScheduleText = computed(() => {
  const item = marathon.value
  if (!item) return ''
  if (!item.startDate && !item.endDate) return '개최 일정 미등록'

  const startText = item.startDate ? formatKoreanDate(item.startDate, true) : ''
  const endText =
    item.endDate && item.endDate !== item.startDate ? formatKoreanDate(item.endDate, false) : ''
  const datePart = endText
    ? `${startText} ~ ${endText}`
    : startText || formatKoreanDate(item.endDate, true)
  const timePart = formatTime(item.startTime)
  return timePart ? `${datePart} (${timePart} 출발)` : datePart
})

const venueText = computed(() => {
  const item = marathon.value
  if (!item) return ''
  return item.venue || item.region || '장소 미등록'
})

const registrationInfo = computed(() => {
  const item = marathon.value
  if (!item) return { label: '', period: '', statusClass: '' }
  const start = item.regStartDate
  const end = item.regEndDate
  let period = ''
  if (start && end) period = `${formatShortDate(start)} ~ ${formatShortDate(end)}`
  else if (start) period = `${formatShortDate(start)}부터`
  else if (end) period = `${formatShortDate(end)}까지`

  return { label: status.value.registration, period, statusClass: status.value.key }
})

const hostSummary = computed(() => {
  const hosts = marathon.value?.extraInfo?.hosts
  if (!hosts) return ''
  const items = []
  if (hosts.organizer) items.push(`주최 ${hosts.organizer}`)
  if (hosts.manager && hosts.manager !== hosts.organizer) items.push(`주관 ${hosts.manager}`)
  if (hosts.sponsor) items.push(`후원 ${hosts.sponsor}`)
  return items.join(' · ')
})

const extraFacts = computed(() => {
  const item = marathon.value
  if (!item) return []
  const list = []
  if (item.address) list.push({ label: '주소', value: item.address })
  if (item.scale != null && item.scale > 0) {
    list.push({ label: '참가 규모', value: `약 ${item.scale.toLocaleString('ko-KR')}명` })
  }
  if (hostSummary.value) list.push({ label: '주최·주관', value: hostSummary.value })
  if (item.extraInfo?.souvenir) list.push({ label: '기념품', value: item.extraInfo.souvenir })
  if (item.extraInfo?.park) list.push({ label: '주차 안내', value: item.extraInfo.park })
  if (item.extraInfo?.program) list.push({ label: '프로그램', value: item.extraInfo.program })
  if (item.extraInfo?.memo) list.push({ label: '참고 안내', value: item.extraInfo.memo })
  return list
})

const officialUrl = computed(() => {
  const site = marathon.value?.officialSite
  return isExternalHttpUrl(site) ? site : ''
})

const courses = computed(() => (Array.isArray(marathon.value?.courses) ? marathon.value.courses : []))

const selectedCourse = computed(() => {
  if (!courses.value.length) return null
  return courses.value.find((item) => item.courseId === selectedCourseId.value) || courses.value[0]
})

function courseLabel(course) {
  if (!course) return ''
  return course.rawName?.trim() || course.courseType || '종목'
}

function formatPrice(price) {
  if (price == null) return '참가비 미등록'
  if (Number(price) === 0) return '무료'
  return `${Number(price).toLocaleString('ko-KR')}원`
}

const publishedCourseMeta = computed(() =>
  matchPublishedCourse(publishedCatalog.value, marathon.value, selectedCourse.value),
)

const hasVerifiedCourseMap = computed(() => Boolean(publishedCourseMeta.value && courseFeature.value))

const courseOriginLabel = computed(() => {
  const meta = publishedCourseMeta.value
  if (!meta) return ''
  let base = '주최 측 공개 경로'
  if (meta.sourceType === 'gpxkorea-reconstruction') base = 'GPX코리아 참고 경로'
  else if (meta.reconstructed) base = '공식 안내도 기반 복원 경로'

  if (meta.reviewStatus === 'unreviewed') return `${base} · 미검증 참고`
  if (meta.reviewStatus === 'failed') return `${base} · 검증 실패(참고)`
  return base
})

const courseStatusLine = computed(() => {
  if (courseLoading.value) return '코스 지도를 불러오고 있습니다.'
  if (hasVerifiedCourseMap.value) {
    const parts = [courseOriginLabel.value]
    const trackKm =
      courseFeature.value?.properties?.trackLengthKm ?? publishedCourseMeta.value?.trackLengthKm
    if (Number.isFinite(trackKm)) {
      parts.push(`경로 ${trackKm.toFixed(2)} km`)
    }
    return parts.join(' · ')
  }
  if (courseLoadError.value) return '코스 지도를 불러오지 못했습니다. 공식 코스 안내를 확인해 주세요.'
  return '이 종목의 코스 지도 자료가 없습니다.'
})

const courseSourceUrl = computed(() => {
  const featureSource = courseFeature.value?.properties?.source
  if (isExternalHttpUrl(featureSource)) return featureSource
  if (isExternalHttpUrl(publishedCourseMeta.value?.source)) return publishedCourseMeta.value.source
  return officialUrl.value
})

const courseFootnote = computed(() => {
  if (!hasVerifiedCourseMap.value) {
    return '검증 통과된 코스 지도가 등록되면 이 영역에 경로·출발·도착·반환점이 표시됩니다.'
  }
  const props = courseFeature.value?.properties || {}
  const meta = publishedCourseMeta.value
  const parts = []
  if (Number.isFinite(props.advertisedDistanceKm)) {
    parts.push(`안내 거리 ${props.advertisedDistanceKm} km`)
  }
  if (Number.isFinite(props.trackLengthKm)) {
    parts.push(`${meta.reconstructed ? '복원' : '경로'} 거리 ${props.trackLengthKm.toFixed(2)} km`)
  }
  if (meta.sourceType === 'gpxkorea-reconstruction') {
    parts.push('출처 GPX코리아 · © OpenStreetMap contributors · ODbL')
  } else if (meta.reconstructed) {
    parts.push('공식 안내도 기반 복원 · 출발·도착·반환 위치는 참고용입니다')
  } else {
    parts.push('출처 주최 측 공개 자료 · © OpenStreetMap contributors')
  }
  if (meta.reviewNote) {
    parts.push(meta.reviewNote)
  }
  return parts.join(' · ')
})

const contactPhoneHref = computed(() => {
  const phone = marathon.value?.extraInfo?.hosts?.phone
  if (!phone) return ''
  const digits = phone.replace(/[^\d+]/g, '')
  return digits ? `tel:${digits}` : ''
})

async function loadSelectedCourseGeoJson() {
  const seq = ++courseRequestSeq
  courseFeature.value = null
  courseLoadError.value = ''

  const meta = publishedCourseMeta.value
  if (!meta) {
    courseLoading.value = false
    return
  }

  courseLoading.value = true
  try {
    const feature = await fetchPublishedCourseGeoJson(meta.geojsonUrl)
    if (seq !== courseRequestSeq) return
    courseFeature.value = feature
  } catch (error) {
    if (seq !== courseRequestSeq) return
    courseLoadError.value = error.message || '코스 지도를 불러오지 못했습니다.'
  } finally {
    if (seq === courseRequestSeq) {
      courseLoading.value = false
    }
  }
}

watch(publishedCourseMeta, loadSelectedCourseGeoJson, { immediate: true })

async function loadMarathonReviews(marathonId) {
  const seq = ++reviewRequestSeq
  reviewsLoading.value = true
  reviewsError.value = ''
  reviewsTotalCount.value = 0
  previewReviews.value = []

  try {
    const pageData = await marathonReviewsRequest(marathonId, 1)
    if (seq !== reviewRequestSeq) return
    reviewsTotalCount.value = Number(pageData.totalCount) || 0
    previewReviews.value = Array.isArray(pageData.posts) ? pageData.posts.slice(0, 3) : []
  } catch (error) {
    if (seq !== reviewRequestSeq) return
    reviewsError.value = error.message || '러너 리뷰를 불러오지 못했습니다.'
  } finally {
    if (seq === reviewRequestSeq) {
      reviewsLoading.value = false
    }
  }
}

let detailSeq = 0
async function loadMarathon() {
  const seq = ++detailSeq
  reviewRequestSeq++
  const rawId = String(route.params.id || '').trim()
  loading.value = true
  notFound.value = false
  errorMessage.value = ''
  marathon.value = null
  selectedCourseId.value = null
  reviewsTotalCount.value = 0
  previewReviews.value = []
  reviewsError.value = ''

  if (!/^\d+$/.test(rawId) || Number(rawId) <= 0) {
    loading.value = false
    notFound.value = true
    document.title = '대회를 찾을 수 없습니다 · 런슐랭'
    return
  }

  try {
    const [data, catalog] = await Promise.all([
      marathonDetailRequest(rawId),
      loadPublishedCourseCatalog(),
    ])
    if (seq !== detailSeq) return
    publishedCatalog.value = catalog
    marathon.value = data
    const requested = data.courses?.find(course => String(course.courseId) === route.query?.courseId)
    selectedCourseId.value = requested?.courseId ?? data.courses?.[0]?.courseId ?? null
    document.title = `${data.name} · 런슐랭`
    if (finished.value) loadMarathonReviews(data.marathonId)
  } catch (error) {
    if (seq !== detailSeq) return
    if (error.status === 404) {
      notFound.value = true
      document.title = '대회를 찾을 수 없습니다 · 런슐랭'
    } else {
      errorMessage.value = error.message || '대회 정보를 불러오지 못했습니다.'
      document.title = '대회 조회 오류 · 런슐랭'
    }
  } finally {
    if (seq === detailSeq) loading.value = false
  }
}

watch([() => route.params.id, today], loadMarathon, { immediate: true })

onBeforeUnmount(() => {
  detailSeq++
  reviewRequestSeq++
  document.title = previousTitle
})
</script>

<template>
  <div class="bar">
    <b>대회 안내</b>
    <span>{{ runningMeta || '마라톤 대회' }}</span>
  </div>

  <div v-if="loading" class="state-box" aria-live="polite">
    <h2>대회 안내를 펼치고 있습니다</h2>
    <p>종목과 대회 기본 정보를 불러오는 중입니다.</p>
  </div>

  <div v-else-if="notFound" class="state-box" aria-live="polite">
    <span class="label">404 · NOT FOUND</span>
    <h2>찾으시는 마라톤 대회가 없습니다</h2>
    <p>대회 번호가 잘못되었거나 아직 등록되지 않은 대회입니다.</p>
    <div class="buttons" style="justify-content: center">
      <RouterLink class="btn primary" to="/">대회 목록으로</RouterLink>
      <RouterLink class="btn" to="/community">여행기 보기</RouterLink>
    </div>
  </div>

  <div v-else-if="errorMessage" class="state-box" aria-live="polite">
    <span class="label">LOAD FAILED</span>
    <h2>대회 정보를 불러오지 못했습니다</h2>
    <p>{{ errorMessage }}</p>
    <div class="buttons" style="justify-content: center">
      <button type="button" class="btn primary" @click="loadMarathon">다시 시도</button>
      <RouterLink class="btn" to="/">홈으로 이동</RouterLink>
    </div>
  </div>

  <div v-else-if="marathon" class="spread">
    <section aria-labelledby="race-title">
      <div class="row">
        <div class="kicker">{{ raceDateKicker }}</div>
        <span class="race-badge" :class="status.key">{{ status.label }}</span>
      </div>

      <h1 id="race-title">{{ displayTitle }}</h1>
      <CalendarButton :id="marathon.marathonId" />
      <nav v-if="editionTimeline.length > 1" class="edition-timeline" aria-label="연도별 대회 상세">
        <template v-for="(edition, index) in editionTimeline" :key="edition.marathonId">
          <span v-if="index" class="year-line" aria-hidden="true"></span>
          <span v-if="edition.year === marathon.editionYear" class="year" aria-current="page"
            :aria-label="`${edition.year}년`" :ref="revealCurrentYear">
            {{ edition.year }}
          </span>
          <RouterLink v-else class="year" :to="`/marathons/${edition.marathonId}`"
            :aria-label="`${edition.year}년 대회 상세`">
            {{ edition.year }}
          </RouterLink>
        </template>
      </nav>
      <p v-if="marathon.description" class="race-desc">{{ marathon.description }}</p>

      <div class="line">
        <span>개최일</span>
        <b>{{ eventScheduleText }}</b>
      </div>
      <div class="line">
        <span>개최 지역</span>
        <b>{{ venueText }}</b>
      </div>
      <div class="line">
        <span>접수</span>
        <b class="reg-value">
          <span class="reg-tag" :class="`is-${registrationInfo.statusClass}`">{{ registrationInfo.label }}</span>
          <small v-if="registrationInfo.period">{{ registrationInfo.period }}</small>
        </b>
      </div>
      <div v-if="selectedCourse" class="line">
        <span>선택 종목 참가비</span>
        <b>{{ courseLabel(selectedCourse) }} · {{ formatPrice(selectedCourse.price) }}</b>
      </div>

      <div v-if="courses.length" class="course-selector">
        <span class="label">참가 종목</span>
        <div class="chips" role="group" aria-label="참가 종목 선택">
          <button
            v-for="course in courses"
            :key="course.courseId"
            type="button"
            :class="{ selected: selectedCourse?.courseId === course.courseId }"
            :aria-pressed="selectedCourse?.courseId === course.courseId"
            @click="selectedCourseId = course.courseId"
          >
            {{ courseLabel(course) }} · {{ formatPrice(course.price) }}
          </button>
        </div>
      </div>

      <details v-if="extraFacts.length" class="extra-facts">
        <summary>세부 안내 더 보기 ({{ extraFacts.length }})</summary>
        <div class="extra-list">
          <div v-for="fact in extraFacts" :key="fact.label" class="line">
            <span>{{ fact.label }}</span>
            <b class="fact-value">{{ fact.value }}</b>
          </div>
        </div>
      </details>

      <p
        v-if="marathon.extraInfo?.hosts?.phone || marathon.extraInfo?.hosts?.email"
        class="contact-line"
      >
        대회 문의 ·
        <a v-if="contactPhoneHref" :href="contactPhoneHref">{{ marathon.extraInfo.hosts.phone }}</a>
        <span v-else-if="marathon.extraInfo?.hosts?.phone">{{ marathon.extraInfo.hosts.phone }}</span>
        <template v-if="marathon.extraInfo?.hosts?.phone && marathon.extraInfo?.hosts?.email"> · </template>
        <a v-if="marathon.extraInfo?.hosts?.email" :href="`mailto:${marathon.extraInfo.hosts.email}`">
          {{ marathon.extraInfo.hosts.email }}
        </a>
      </p>

      <MarathonVerificationBox
        v-if="finished"
        :marathon-id="marathon.marathonId"
        :marathon-name="marathon.name"
      />

      <div class="buttons">
        <RouterLink
          v-if="target"
          class="btn primary"
          :to="reviewWriteRoute(target)"
        >
          {{ finished ? '리뷰 쓰기' : '지난 대회 리뷰 쓰러가기' }}
        </RouterLink>
        <RouterLink class="btn" to="/ai-chat">다른 대회 찾기</RouterLink>
        <a
          v-if="officialUrl"
          class="btn"
          :href="officialUrl"
          target="_blank"
          rel="noopener noreferrer"
        >
          공식 홈페이지 ↗
        </a>
      </div>
    </section>

    <section aria-label="코스 안내와 러너 리뷰">
      <div class="row">
        <div class="course-title-row">
          <h2>코스 안내</h2>
          <b v-if="selectedCourse" class="course-badge">{{ courseLabel(selectedCourse) }}</b>
        </div>
        <a
          v-if="courseSourceUrl"
          class="source-link"
          :href="courseSourceUrl"
          target="_blank"
          rel="noopener noreferrer"
        >
          공식 코스 ↗
        </a>
      </div>
      <small class="course-status">{{ courseStatusLine }}</small>

      <div class="map-frame" :class="{ 'has-map': hasVerifiedCourseMap }">
        <MarathonCourseMap
          v-if="hasVerifiedCourseMap"
          :feature="courseFeature"
          :reconstructed="Boolean(publishedCourseMeta?.reconstructed)"
        />
        <div v-else-if="courseLoading" class="map-empty">
          <strong>코스 지도를 불러오고 있습니다</strong>
          <small>선택한 종목의 경로를 준비하는 중입니다.</small>
        </div>
        <div v-else class="map-empty">
          <strong>이 종목의 지도 자료가 없습니다</strong>
          <small>코스는 공식 홈페이지에서 확인할 수 있습니다.</small>
        </div>
      </div>
      <small class="map-footnote">{{ courseFootnote }}</small>

      <EditionReviewCard
        v-if="!finished && marathon.previousFinishedEdition"
        :key="marathon.previousFinishedEdition.marathonId"
        :edition="marathon.previousFinishedEdition"
        :stats="marathon.previousReviewStats || []"
        :course="selectedCourse?.courseType"
      />
      <p v-else-if="!finished" class="review-note">
        아직 종료된 이전 대회가 없어요. 이번 대회가 끝나면 리뷰를 남길 수 있어요.
      </p>
      <template v-if="finished">
        <div class="row review-heading">
          <h2>뛰어본 사람들</h2>
          <RouterLink :to="`/marathons/${marathon.marathonId}/reviews`">
            전체 리뷰 ({{ reviewsTotalCount.toLocaleString('ko-KR') }}) ↗
          </RouterLink>
        </div>

        <EditionReviewCard
          v-if="marathon.reviewStats?.some(row => row.ratingCount)"
          :edition="{ marathonId: marathon.marathonId, year: marathon.editionYear }"
          :stats="marathon.reviewStats"
          :course="selectedCourse?.courseType"
          current
        />
        <p v-if="reviewsLoading" class="review-note">이 대회의 러너 리뷰를 불러오고 있습니다.</p>
        <div v-else-if="reviewsError" class="note">
          <p>{{ reviewsError }}</p>
          <button type="button" class="btn" @click="loadMarathonReviews(marathon.marathonId)">다시 시도</button>
        </div>
        <MarathonReviewSummary
          v-else-if="reviewsTotalCount >= AI_SUMMARY_MIN_REVIEWS"
          :key="marathon.marathonId"
          :marathon-id="marathon.marathonId"
        />
        <div v-else-if="previewReviews.length > 0" class="review-preview-list">
          <RouterLink
            v-for="review in previewReviews"
            :key="review.postId"
            class="line"
            :to="`/community/posts/${review.postId}`"
          >
            <div>
              <strong>
                {{ review.title }}
                <VerifiedBadge v-if="review.verifiedParticipation" />
              </strong>
              <small>{{ review.region }} · <AuthorVerificationLink :member-id="review.memberId" :author-name="review.authorName" /></small>
            </div>
            ↗
          </RouterLink>
        </div>
        <p v-else class="review-note">아직 등록된 리뷰가 없어요. 첫 후기를 남겨보세요.</p>
      </template>
    </section>
  </div>
</template>

<style scoped>
.race-desc {
  margin-bottom: 16px;
}

.edition-timeline {
  position: relative;
  display: flex;
  margin: 10px 0 12px;
  overflow-x: auto;
  scrollbar-width: thin;
}

.year-line {
  flex: 1 0 0;
  height: 1px;
  margin-top: 12px;
  background: #ac926a;
}

.year {
  position: relative;
  flex: 0 0 clamp(48px, 12vw, 58px);
  min-height: 46px;
  padding-top: 22px;
  text-align: center;
  color: #554836;
  font: 16px/1.3 Georgia, var(--serif);
  font-variant-numeric: lining-nums tabular-nums;
  text-decoration: none;
}

.year::before {
  content: '';
  position: absolute;
  top: 12px;
  inset-inline: 0;
  height: 1px;
  background: #ac926a;
}

.year:first-child::before { left: 50%; }
.year:last-child::before { right: 50%; }

.year::after {
  content: '';
  position: absolute;
  box-sizing: border-box;
  top: 8px;
  left: 50%;
  transform: translateX(-50%);
  width: 9px;
  height: 9px;
  border: 1px solid #8d7350;
  border-radius: 50%;
  background: var(--paper);
}

.year[aria-current], a.year:hover, a.year:focus-visible { color: var(--red); }
.year[aria-current] { font-weight: 700; }
.year[aria-current]::after {
  background: var(--red);
  border-color: var(--red);
  box-shadow: 0 0 0 3px var(--paper), 0 0 0 4px var(--red);
}

a.year:hover::after, a.year:focus-visible::after {
  background: var(--red);
  border-color: var(--red);
}
a.year:focus-visible { outline-offset: -2px; }

.race-badge.open, .race-badge.race { color: #285447; border-color: currentColor; }
.race-badge.unknown, .race-badge.closed { color: #705d46; border-color: currentColor; }
.race-badge {
  border: 1px solid var(--red);
  color: var(--red);
  padding: 3px 9px;
  font-size: 12px;
  font-weight: 700;
}

.reg-value {
  display: flex;
  flex-direction: column;
  align-items: flex-end;
  gap: 2px;
  text-align: right;
}

.reg-tag {
  font-size: 13px;
}

.reg-tag.is-open {
  color: var(--pine);
}

.reg-tag.is-closed {
  color: var(--red);
}

.course-selector {
  margin-top: 20px;
}

.extra-facts {
  margin-top: 16px;
}

.fact-value {
  text-align: right;
  max-width: 65%;
  font-weight: 600;
}

.contact-line {
  margin-top: 16px;
  font-size: 13px;
}

.contact-line a {
  color: var(--red);
  text-decoration: underline;
}

.source-link {
  font-size: 13px;
  font-weight: 700;
  color: var(--red);
  white-space: nowrap;
}

.course-status {
  display: block;
  margin-top: 6px;
}

.course-title-row {
  display: flex;
  align-items: center;
  gap: 10px;
  flex-wrap: wrap;
}

.course-badge {
  display: inline-block;
  background: #28483f;
  color: #fff;
  padding: 3px 10px;
  border-top: 4px solid #c29b63;
  font-size: 12px;
  line-height: 1.3;
  transform: rotate(-4deg);
}

.map-frame {
  position: relative;
  height: 290px;
  margin: 14px 0 8px;
  background: #e5d8b8;
  border: 1px solid var(--line);
  overflow: hidden;
}

.map-empty {
  height: 100%;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 6px;
  text-align: center;
  padding: 20px;
}

.map-footnote {
  display: block;
  font-size: 12px;
  line-height: 1.5;
}

.review-heading {
  margin-top: 28px;
}

.review-heading a {
  font-size: 14px;
  font-weight: 700;
  color: var(--red);
  white-space: nowrap;
}

.review-note {
  margin-top: 12px;
}
</style>
