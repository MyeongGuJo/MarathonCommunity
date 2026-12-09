<script setup>
import { computed, onBeforeUnmount, ref, watch } from 'vue'
import { RouterLink, useRoute } from 'vue-router'
import MarathonCourseMap from '../components/MarathonCourseMap.vue'
import { marathonDetailRequest, marathonReviewsRequest } from '../services/api'
import {
  fetchPublishedCourseGeoJson,
  loadPublishedCourseCatalog,
  matchPublishedCourse,
} from '../services/publishedCourses'

const route = useRoute()

const marathon = ref(null)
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

const reviewsTotalCount = ref(0)
const reviewSnippets = ref([])
const reviewsLoading = ref(false)
const reviewsError = ref('')
let reviewRequestSeq = 0

function todayIsoDate() {
  const now = new Date()
  const year = now.getFullYear()
  const month = String(now.getMonth() + 1).padStart(2, '0')
  const day = String(now.getDate()).padStart(2, '0')
  return `${year}-${month}-${day}`
}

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
  const start = marathon.value?.startDate
  if (!start || typeof start !== 'string') return ''
  const match = start.match(/^(\d{4})/)
  return match ? match[1] : ''
})

const displayTitle = computed(() => {
  const name = marathon.value?.name?.trim() || ''
  if (!name) return ''
  if (raceYear.value && name.startsWith(`${raceYear.value} `)) {
    return name.slice(raceYear.value.length + 1).trim()
  }
  return name
})

const isRaceEnded = computed(() => {
  const referenceDate = marathon.value?.endDate || marathon.value?.startDate
  if (!referenceDate) return false
  return referenceDate < todayIsoDate()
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

  const startText = item.startDate ? formatKoreanDate(item.startDate, !raceYear.value) : ''
  const endText = item.endDate && item.endDate !== item.startDate
    ? formatKoreanDate(item.endDate, false)
    : ''
  const datePart = endText ? `${startText} ~ ${endText}` : (startText || formatKoreanDate(item.endDate, true))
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
  const today = todayIsoDate()

  if (!start && !end) {
    return {
      label: isRaceEnded.value ? '접수 마감' : '접수 일정 미등록',
      period: '',
      statusClass: isRaceEnded.value ? 'closed' : 'unknown',
    }
  }

  let period = ''
  if (start && end) period = `${formatShortDate(start)} ~ ${formatShortDate(end)}`
  else if (start) period = `${formatShortDate(start)}부터`
  else period = `${formatShortDate(end)}까지`

  if (isRaceEnded.value || (end && today > end)) {
    return { label: '접수 마감', period, statusClass: 'closed' }
  }
  if (start && today < start) {
    return { label: '접수 예정', period, statusClass: 'upcoming' }
  }
  return { label: '접수 중', period, statusClass: 'open' }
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

const courses = computed(() => Array.isArray(marathon.value?.courses) ? marathon.value.courses : [])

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
  return `${Number(price).toLocaleString('ko-KR')}원`
}

function resolveCourseBib(course) {
  if (!course) return { value: '코스', unit: '', isText: true }
  const raw = (course.rawName || '').trim()
  const type = (course.courseType || '').trim().toUpperCase()

  const kmMatch = raw.match(/(\d+(?:\.\d+)?)\s*(?:km|k)\b/i)
  if (kmMatch) {
    return { value: kmMatch[1], unit: 'KM', isText: false }
  }
  const meterMatch = raw.match(/(\d+(?:\.\d+)?)\s*m\b/i)
  if (meterMatch && !/km/i.test(raw)) {
    return { value: meterMatch[1], unit: 'M', isText: false }
  }
  if (/\bhalf\b|하프/i.test(raw) || type === 'HALF') {
    return { value: '21.1', unit: 'KM', isText: false }
  }
  if (/\bfull\b|풀코스|풀/i.test(raw) || type === 'FULL') {
    return { value: '42.195', unit: 'KM', isText: false }
  }
  if (type === '10K') return { value: '10', unit: 'KM', isText: false }
  if (type === '5K') return { value: '5', unit: 'KM', isText: false }

  return { value: courseLabel(course), unit: '', isText: true }
}

const courseBib = computed(() => resolveCourseBib(selectedCourse.value))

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
    const trackKm = courseFeature.value?.properties?.trackLengthKm ?? publishedCourseMeta.value?.trackLengthKm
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

const contactPhoneHref = computed(() => {
  const phone = marathon.value?.extraInfo?.hosts?.phone
  if (!phone) return ''
  const digits = phone.replace(/[^\d+]/g, '')
  return digits ? `tel:${digits}` : ''
})

function reviewExcerpt(post, maxLength = 88) {
  const text = (post?.content || '').replace(/\s+/g, ' ').trim()
  if (!text) return post?.title || ''
  if (text.length <= maxLength) return text
  return `${text.slice(0, maxLength).trimEnd()}…`
}

function formatReviewDate(value) {
  if (!value) return ''
  const date = new Date(value)
  if (Number.isNaN(date.getTime())) return ''
  return date.toLocaleDateString('ko-KR')
}

async function loadMarathonReviews(marathonId) {
  const seq = ++reviewRequestSeq
  reviewsLoading.value = true
  reviewsError.value = ''
  reviewsTotalCount.value = 0
  reviewSnippets.value = []

  try {
    const pageData = await marathonReviewsRequest(marathonId, 1)
    if (seq !== reviewRequestSeq) return
    reviewsTotalCount.value = Number(pageData.totalCount) || 0
    reviewSnippets.value = Array.isArray(pageData.posts) ? pageData.posts.slice(0, 2) : []
  } catch (error) {
    if (seq !== reviewRequestSeq) return
    reviewsError.value = error.message || '러너 리뷰를 불러오지 못했습니다.'
  } finally {
    if (seq === reviewRequestSeq) {
      reviewsLoading.value = false
    }
  }
}

async function loadMarathon() {
  const rawId = String(route.params.id || '').trim()
  loading.value = true
  notFound.value = false
  errorMessage.value = ''
  marathon.value = null
  selectedCourseId.value = null
  reviewsTotalCount.value = 0
  reviewSnippets.value = []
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
    publishedCatalog.value = catalog
    marathon.value = data
    selectedCourseId.value = data.courses?.[0]?.courseId ?? null
    document.title = `${data.name} · 런슐랭`
    loadMarathonReviews(data.marathonId)
  } catch (error) {
    if (error.status === 404) {
      notFound.value = true
      document.title = '대회를 찾을 수 없습니다 · 런슐랭'
    } else {
      errorMessage.value = error.message || '대회 정보를 불러오지 못했습니다.'
      document.title = '대회 조회 오류 · 런슐랭'
    }
  } finally {
    loading.value = false
  }
}

watch(() => route.params.id, loadMarathon, { immediate: true })

onBeforeUnmount(() => {
  document.title = previousTitle
})
</script>

<template>
  <div class="rs-shell">
    <header class="rs-mast">
      <RouterLink class="rs-brand" to="/">
        런슐랭<i>Race Guide</i>
      </RouterLink>
      <nav class="rs-index" aria-label="안내책자 목차">
        <a v-if="marathon" href="#entry">참가 종목</a>
        <a v-if="marathon" href="#course-title">코스 지도</a>
        <a v-if="marathon" href="#reviews">러너 리뷰</a>
        <RouterLink to="/community">커뮤니티</RouterLink>
      </nav>
    </header>

    <main v-if="loading" class="rs-state-book" aria-live="polite">
      <div class="rs-state-card">
        <p class="rs-state-kicker">LOADING RACE GUIDE</p>
        <h1>대회 안내를 펼치고 있습니다</h1>
        <p>종목과 대회 기본 정보를 불러오는 중입니다.</p>
      </div>
    </main>

    <main v-else-if="notFound" class="rs-state-book" aria-live="polite">
      <div class="rs-state-card">
        <p class="rs-state-kicker">404 · NOT FOUND</p>
        <h1>찾으시는 마라톤 대회가 없습니다</h1>
        <p>대회 번호가 잘못되었거나 아직 등록되지 않은 대회입니다.</p>
        <div class="rs-state-actions">
          <RouterLink class="rs-btn rs-btn-primary" to="/community">커뮤니티로 돌아가기</RouterLink>
          <RouterLink class="rs-btn" to="/">홈으로 이동</RouterLink>
        </div>
      </div>
    </main>

    <main v-else-if="errorMessage" class="rs-state-book" aria-live="polite">
      <div class="rs-state-card">
        <p class="rs-state-kicker">LOAD FAILED</p>
        <h1>대회 정보를 불러오지 못했습니다</h1>
        <p>{{ errorMessage }}</p>
        <div class="rs-state-actions">
          <button type="button" class="rs-btn rs-btn-primary" @click="loadMarathon">다시 시도</button>
          <RouterLink class="rs-btn" to="/community">커뮤니티로 돌아가기</RouterLink>
        </div>
      </div>
    </main>

    <main v-else-if="marathon" class="rs-book" :aria-label="`${marathon.name} 안내책자`">
      <section class="rs-page rs-left" aria-labelledby="race-title">
        <div class="rs-running">
          <span>대회 안내</span>
          <span>{{ runningMeta }}</span>
        </div>

        <div class="rs-cover" :class="{ 'has-stamp': isRaceEnded }">
          <div v-if="raceYear" class="rs-cover-year">{{ raceYear }}</div>
          <h1 id="race-title">{{ displayTitle }}</h1>
          <p v-if="marathon.description">{{ marathon.description }}</p>
          <div v-if="isRaceEnded" class="rs-status-stamp" aria-label="대회 종료">
            대회<br />종료
          </div>
        </div>

        <dl class="rs-facts">
          <div>
            <dt>개최일</dt>
            <dd>{{ eventScheduleText }}</dd>
          </div>
          <div>
            <dt>대회 장소</dt>
            <dd>{{ venueText }}</dd>
          </div>
          <div>
            <dt>접수</dt>
            <dd class="rs-reg-cell">
              <span class="rs-reg-badge" :class="`is-${registrationInfo.statusClass}`">{{ registrationInfo.label }}</span>
              <span v-if="registrationInfo.period" class="rs-reg-period">{{ registrationInfo.period }}</span>
            </dd>
          </div>
          <div v-for="fact in extraFacts" :key="fact.label">
            <dt>{{ fact.label }}</dt>
            <dd>{{ fact.value }}</dd>
          </div>
        </dl>

        <a
          v-if="officialUrl"
          class="rs-official"
          :href="officialUrl"
          target="_blank"
          rel="noopener noreferrer"
        >
          공식 홈페이지 ↗
        </a>
        <span v-else class="rs-official-empty">공식 홈페이지 미등록</span>

        <section id="entry" aria-labelledby="event-types">
          <div class="rs-entry-head">
            <h2 id="event-types" class="rs-section-title">참가 종목</h2>
            <span>참가비</span>
          </div>
          <div v-if="courses.length" class="rs-choices" role="group" aria-labelledby="event-types">
            <button
              v-for="course in courses"
              :key="course.courseId"
              type="button"
              :aria-pressed="selectedCourse?.courseId === course.courseId"
              @click="selectedCourseId = course.courseId"
            >
              <span>{{ courseLabel(course) }}</span>
              <small>{{ formatPrice(course.price) }}</small>
            </button>
          </div>
          <p v-else class="rs-choices-empty">등록된 참가 종목 정보가 없습니다.</p>
        </section>

        <p
          v-if="marathon.extraInfo?.hosts?.phone || marathon.extraInfo?.hosts?.email"
          class="rs-contact"
        >
          대회 문의
          <a v-if="contactPhoneHref" :href="contactPhoneHref">{{ marathon.extraInfo.hosts.phone }}</a>
          <span v-else-if="marathon.extraInfo?.hosts?.phone">{{ marathon.extraInfo.hosts.phone }}</span>
          <template v-if="marathon.extraInfo?.hosts?.phone && marathon.extraInfo?.hosts?.email"> · </template>
          <a
            v-if="marathon.extraInfo?.hosts?.email"
            :href="`mailto:${marathon.extraInfo.hosts.email}`"
          >
            {{ marathon.extraInfo.hosts.email }}
          </a>
        </p>

        <div class="rs-page-bottom">
          <span>런슐랭 대회 가이드</span>
          <span>1</span>
        </div>
      </section>

      <section class="rs-page rs-right" aria-label="코스 지도와 러너 리뷰">
        <div class="rs-running">
          <span>코스 안내</span>
          <span>{{ venueText }}</span>
        </div>

        <section aria-labelledby="course-title">
          <div class="rs-map-head">
            <div>
              <h2 id="course-title" class="rs-section-title">
                코스 지도<template v-if="selectedCourse"> · <span aria-live="polite">{{ courseLabel(selectedCourse) }}</span></template>
              </h2>
              <p>{{ courseStatusLine }}</p>
            </div>
            <a
              v-if="courseSourceUrl"
              :href="courseSourceUrl"
              target="_blank"
              rel="noopener noreferrer"
            >
              공식 코스 안내 ↗
            </a>
          </div>

          <div class="rs-map-area" :class="{ 'has-map': hasVerifiedCourseMap }">
            <div class="rs-course-bib" :class="{ 'is-text': courseBib.isText }" aria-label="선택한 종목의 거리">
              <span class="rs-bib-brand">런슐랭</span>
              <span class="rs-bib-body">
                <strong>{{ courseBib.value }}</strong>
                <span v-if="courseBib.unit" class="rs-bib-unit">{{ courseBib.unit }}</span>
              </span>
            </div>

            <MarathonCourseMap
              v-if="hasVerifiedCourseMap"
              :feature="courseFeature"
              :reconstructed="Boolean(publishedCourseMeta?.reconstructed)"
            />

            <div v-else-if="courseLoading" class="rs-map-empty">
              <div>
                <strong>코스 지도를 불러오고 있습니다</strong>
                <p>선택한 종목의 검증된 경로를 준비하는 중입니다.</p>
              </div>
            </div>

            <div v-else class="rs-map-empty">
              <div>
                <strong>이 종목의 지도 자료가 없습니다</strong>
                <p>코스는 공식 홈페이지에서 확인할 수 있습니다.</p>
                <a
                  v-if="courseSourceUrl"
                  class="rs-map-empty-link"
                  :href="courseSourceUrl"
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  공식 코스 안내 보기 ↗
                </a>
              </div>
            </div>
          </div>

          <p class="rs-map-note">{{ courseFootnote }}</p>
        </section>

        <section class="rs-review" id="reviews" aria-labelledby="review-title">
          <div class="rs-review-heading">
            <div>
              <span class="rs-review-kicker">
                <template v-if="reviewsLoading">러너 후기 불러오는 중</template>
                <template v-else-if="reviewsError">러너 후기 조회 오류</template>
                <template v-else>러너 후기 {{ reviewsTotalCount.toLocaleString('ko-KR') }}건</template>
              </span>
              <h2 id="review-title">뛰어본 사람들</h2>
            </div>
            <RouterLink class="rs-review-link" :to="`/marathons/${marathon.marathonId}/reviews`">
              전체 리뷰 보기 →
            </RouterLink>
          </div>

          <div v-if="reviewsLoading" class="rs-review-placeholder">
            <p>이 대회에 연결된 러너 후기를 불러오고 있습니다.</p>
          </div>

          <div v-else-if="reviewsError" class="rs-review-placeholder">
            <p>{{ reviewsError }}</p>
            <button type="button" class="rs-review-retry" @click="loadMarathonReviews(marathon.marathonId)">
              다시 시도
            </button>
          </div>

          <div v-else-if="reviewSnippets.length === 0" class="rs-review-placeholder">
            <p>아직 이 대회에 연결된 러너 후기가 없습니다.</p>
            <RouterLink
              class="rs-review-write-link"
              :to="{ path: '/community/write', query: { marathonId: String(marathon.marathonId) } }"
            >
              첫 후기 작성하기 →
            </RouterLink>
          </div>

          <div v-else class="rs-review-notes" :class="{ 'is-single': reviewSnippets.length === 1 }">
            <RouterLink
              v-for="review in reviewSnippets"
              :key="review.postId"
              class="rs-review-card"
              :to="`/community/posts/${review.postId}`"
            >
              <blockquote>“{{ reviewExcerpt(review) }}”</blockquote>
              <cite>
                <strong>{{ review.title }}</strong>
                <span>{{ review.authorName }} · {{ formatReviewDate(review.createdAt) }}</span>
              </cite>
            </RouterLink>
          </div>
        </section>

        <div class="rs-page-bottom">
          <span>코스와 러너 리뷰</span>
          <span>2</span>
        </div>
      </section>
    </main>
  </div>
</template>

<style scoped>
.rs-shell {
  --rs-ink: #19191a;
  --rs-red: #d50818;
  --rs-red-deep: #b81120;
  --rs-paper: #faf9f7;
  --rs-rule: #d9d8d6;
  --rs-muted: #545352;
  --rs-sans: 'Noto Sans KR', 'DM Sans', 'Segoe UI', 'Malgun Gothic', sans-serif;

  min-height: 100vh;
  padding-bottom: 48px;
  color: var(--rs-ink);
  font: 15px/1.55 var(--rs-sans);
  background: radial-gradient(ellipse at 50% -10%, #363639, #242426 62%, #1d1d1f);
}

.rs-shell a:focus-visible,
.rs-shell button:focus-visible {
  outline: 3px solid #ef2533;
  outline-offset: 3px;
}

.rs-mast {
  width: min(1280px, calc(100% - 64px));
  margin: 0 auto;
  min-height: 77px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 15px;
  color: #f6f5f3;
}

.rs-brand {
  display: inline-flex;
  align-items: baseline;
  color: #faf9f7;
  font-weight: 900;
  font-size: 29px;
  line-height: 1.1;
  letter-spacing: -0.09em;
}

.rs-brand i {
  font-style: normal;
  font-weight: 700;
  font-size: 10px;
  line-height: 1.2;
  text-transform: uppercase;
  letter-spacing: 0.15em;
  color: #ff5963;
  margin-left: 12px;
}

.rs-index {
  display: flex;
  align-items: center;
  gap: 24px;
  font-size: 13px;
}

.rs-index a {
  color: #ecebe9;
  border-bottom: 1px solid #747478;
  padding-bottom: 2px;
  transition: color 0.15s ease, border-color 0.15s ease;
}

.rs-index a:hover,
.rs-index a:focus-visible {
  color: #ff6972;
  border-bottom-color: #ff6972;
}

.rs-book {
  isolation: isolate;
  position: relative;
  width: min(1280px, calc(100% - 64px));
  margin: 0 auto;
  background: var(--rs-paper);
  display: grid;
  grid-template-columns: 44% 56%;
  border-radius: 3px 3px 5px 5px;
  box-shadow:
    0 0 0 7px #131315,
    0 0 0 8px #515155,
    0 18px 0 -5px #101012,
    0 28px 46px rgba(8, 8, 9, 0.79);
}

.rs-book::after {
  content: '';
  position: absolute;
  inset: auto 0 -8px;
  height: 9px;
  z-index: -1;
  border-radius: 0 0 4px 4px;
  background: repeating-linear-gradient(
    180deg,
    #dbdad7 0 1px,
    #aeadaa 1px 2px,
    #e8e7e4 2px 3px
  );
  box-shadow: 0 2px 0 #202023;
  pointer-events: none;
}

.rs-page {
  min-width: 0;
  position: relative;
  display: flex;
  flex-direction: column;
  padding: 29px 33px 22px;
}

.rs-left {
  border-right: 1px solid #a8a7a4;
  border-radius: 3px 0 0 3px;
  background: linear-gradient(90deg, #fefdfb 0, #fefdfb 94%, #e9e8e4 100%);
}

.rs-right {
  border-radius: 0 3px 3px 0;
  background: linear-gradient(90deg, #e7e6e2 0, #faf9f7 5%, #faf9f7 100%);
}

.rs-right::before {
  content: '';
  position: absolute;
  left: 2px;
  top: 0;
  bottom: 0;
  width: 10px;
  background: linear-gradient(90deg, rgba(22, 22, 25, 0.08), transparent);
  pointer-events: none;
}

.rs-running {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 12px;
  border-top: 2px solid var(--rs-red);
  border-bottom: 1px solid #d8d6d2;
  padding: 8px 0;
  font-size: 11px;
  font-weight: 800;
  color: #b6111e;
  letter-spacing: 0.07em;
}

.rs-running span:last-child {
  color: var(--rs-muted);
  letter-spacing: 0;
  font-weight: 700;
}

.rs-cover {
  position: relative;
  padding: 28px 0 22px;
}

.rs-cover-year {
  font-weight: 800;
  font-size: 19px;
  line-height: 1;
  font-variant-numeric: tabular-nums;
  letter-spacing: 0.05em;
  color: #c70a1b;
}

.rs-cover h1 {
  margin: 12px 0 16px;
  font-size: clamp(34px, 4.2vw, 58px);
  font-weight: 900;
  line-height: 1.09;
  letter-spacing: -0.06em;
  word-break: keep-all;
}

.rs-cover p {
  margin: 0;
  max-width: 38ch;
  color: var(--rs-muted);
  font-size: 14px;
  line-height: 1.72;
  word-break: keep-all;
}

.rs-cover.has-stamp p {
  padding-right: 78px;
}

.rs-status-stamp {
  position: absolute;
  right: 4px;
  bottom: 24px;
  display: grid;
  place-content: center;
  width: 66px;
  height: 66px;
  border: 2px solid #bd1321;
  border-radius: 50%;
  outline: 1px dotted #bd1321;
  outline-offset: 4px;
  color: #af0e1b;
  font-weight: 900;
  font-size: 14px;
  letter-spacing: 0.1em;
  line-height: 1.1;
  text-align: center;
  transform: rotate(-12deg);
  background: rgba(254, 253, 251, 0.86);
}

.rs-facts {
  margin: 0;
  border-top: 1px solid #cccac6;
  border-bottom: 1px solid #cccac6;
  padding: 6px 0;
}

.rs-facts > div {
  display: grid;
  grid-template-columns: 84px 1fr;
  gap: 10px;
  padding: 5px 0;
}

.rs-facts dt {
  color: #555453;
  font-size: 12px;
  font-weight: 700;
}

.rs-facts dd {
  margin: 0;
  font-size: 14px;
  font-weight: 700;
  word-break: keep-all;
}

.rs-reg-cell {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px 8px;
}

.rs-reg-badge {
  display: inline-block;
  padding: 1px 7px;
  border-radius: 2px;
  font-size: 11px;
  font-weight: 800;
}

.rs-reg-badge.is-open {
  background: #d50818;
  color: #fff;
}

.rs-reg-badge.is-upcoming {
  background: #19191b;
  color: #fff;
}

.rs-reg-badge.is-closed {
  background: #e7e5e1;
  color: #545352;
}

.rs-reg-badge.is-unknown {
  padding: 0;
  background: transparent;
  color: var(--rs-ink);
  font-size: 14px;
  font-weight: 700;
}

.rs-reg-period {
  color: var(--rs-muted);
  font-size: 12px;
  font-weight: 600;
  font-variant-numeric: tabular-nums;
}

.rs-official,
.rs-official-empty {
  display: inline-block;
  margin: 13px 0 18px;
  font-size: 13px;
  font-weight: 800;
}

.rs-official {
  color: var(--rs-red-deep);
  text-decoration: underline;
  text-underline-offset: 4px;
}

.rs-official-empty {
  color: #777572;
  font-weight: 600;
}

.rs-section-title {
  margin: 0;
  font-size: 22px;
  font-weight: 800;
  line-height: 1.2;
  letter-spacing: -0.05em;
}

.rs-entry-head {
  display: flex;
  align-items: end;
  justify-content: space-between;
  gap: 8px;
  border-bottom: 1px solid #cccac6;
  padding: 0 0 8px;
}

.rs-entry-head span {
  font-size: 12px;
  color: #555453;
}

.rs-choices {
  display: grid;
}

.rs-choices button {
  cursor: pointer;
  background: transparent;
  color: var(--rs-ink);
  border: 0;
  border-bottom: 1px solid #e0dedb;
  text-align: left;
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 10px;
  min-height: 36px;
  padding: 6px 9px;
  transition: background 0.14s ease, color 0.14s ease;
}

.rs-choices button:hover {
  background: #f4f0ef;
}

.rs-choices button[aria-pressed='true'] {
  background: #19191b;
  color: #fff;
  border-color: #19191b;
  box-shadow: inset 4px 0 #ef2533;
  font-weight: 700;
}

.rs-choices small {
  white-space: nowrap;
  font-size: 12px;
  font-variant-numeric: tabular-nums;
  color: var(--rs-muted);
}

.rs-choices button[aria-pressed='true'] small {
  color: #fff;
}

.rs-choices-empty {
  margin: 12px 0;
  color: var(--rs-muted);
  font-size: 13px;
}

.rs-contact {
  margin: 14px 0 18px;
  color: #555453;
  font-size: 12px;
}

.rs-contact a {
  text-decoration: underline;
  text-underline-offset: 3px;
}

.rs-page-bottom {
  margin-top: auto;
  border-top: 1px solid #cccac6;
  display: flex;
  justify-content: space-between;
  padding-top: 8px;
  color: #555453;
  font-size: 11px;
  font-weight: 700;
}

.rs-map-head {
  display: flex;
  justify-content: space-between;
  align-items: end;
  gap: 12px;
  margin: 20px 0 10px;
}

.rs-map-head p {
  margin: 4px 0 0;
  color: var(--rs-muted);
  font-size: 12px;
}

.rs-map-head a {
  font-size: 12px;
  font-weight: 800;
  color: var(--rs-red-deep);
  text-decoration: underline;
  text-underline-offset: 4px;
  white-space: nowrap;
}

.rs-map-area {
  position: relative;
  height: 390px;
  border: 1px solid #cbc9c3;
  background-color: #eeede9;
  background-image:
    repeating-linear-gradient(0deg, transparent 0 39px, rgba(117, 115, 111, 0.14) 39px 40px),
    repeating-linear-gradient(90deg, transparent 0 39px, rgba(117, 115, 111, 0.14) 39px 40px);
}

.rs-course-bib {
  position: absolute;
  z-index: 460;
  left: 16px;
  top: 16px;
  min-width: 99px;
  max-width: 190px;
  text-align: center;
  padding: 0 10px 6px;
  pointer-events: none;
  background: #fffefa;
  border: 1px solid #a5a19b;
  border-radius: 1px;
  box-shadow: 1px 3px 6px rgba(28, 28, 33, 0.24);
  transform: rotate(-4deg);
}

.rs-map-area.has-map .rs-course-bib {
  left: 12px;
  top: auto;
  bottom: 34px;
}

.rs-course-bib::before,
.rs-course-bib::after {
  content: '';
  position: absolute;
  top: 4px;
  width: 4px;
  height: 4px;
  border-radius: 50%;
  background: #2c292a;
}

.rs-course-bib::before {
  left: 4px;
}

.rs-course-bib::after {
  right: 4px;
}

.rs-bib-brand {
  display: block;
  background: var(--rs-red);
  color: #fff;
  font-size: 10px;
  font-weight: 800;
  margin: 0 -10px 5px;
  letter-spacing: 0.09em;
  padding: 2px 0 3px;
}

.rs-bib-body {
  display: inline-flex;
  align-items: baseline;
  justify-content: center;
  gap: 3px;
}

.rs-course-bib strong {
  font-size: 28px;
  font-weight: 900;
  letter-spacing: -0.06em;
  line-height: 1.05;
  font-variant-numeric: tabular-nums;
}

.rs-course-bib.is-text strong {
  font-size: 15px;
  letter-spacing: -0.04em;
  line-height: 1.25;
  word-break: keep-all;
}

.rs-bib-unit {
  font-size: 9px;
  font-weight: 800;
  color: #514c4c;
}

.rs-map-empty {
  height: 100%;
  display: grid;
  place-content: center;
  text-align: center;
  padding: 72px 24px 24px;
  color: #3c3b39;
}

.rs-map-empty strong {
  display: block;
  font-size: 16px;
  font-weight: 800;
}

.rs-map-empty p {
  margin: 6px 0 0;
  color: var(--rs-muted);
  font-size: 13px;
}

.rs-map-empty-link {
  display: inline-block;
  margin-top: 12px;
  color: var(--rs-red-deep);
  font-size: 12px;
  font-weight: 800;
  text-decoration: underline;
  text-underline-offset: 4px;
}

.rs-map-note {
  margin: 0;
  padding: 7px 1px;
  font-size: 11px;
  color: var(--rs-muted);
}

.rs-review {
  border-top: 1px solid #d4d2cd;
  margin-top: 14px;
  margin-bottom: 18px;
  padding-top: 14px;
}

.rs-review-heading {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 8px;
}

.rs-review-kicker {
  display: block;
  color: var(--rs-red-deep);
  font-size: 11px;
  font-weight: 800;
}

.rs-review h2 {
  margin: 2px 0 0;
  font-size: 21px;
  font-weight: 800;
  letter-spacing: -0.05em;
}

.rs-review-link {
  color: var(--rs-red-deep);
  font-size: 13px;
  font-weight: 800;
  border-bottom: 1px solid #dca4aa;
  padding-bottom: 2px;
  white-space: nowrap;
}

.rs-review-placeholder {
  margin-top: 10px;
  padding: 14px 16px;
  background: #f2eeeb;
  border-left: 2px solid var(--rs-red);
}

.rs-review-placeholder p {
  margin: 0;
  color: #474747;
  font-size: 13px;
  line-height: 1.6;
  word-break: keep-all;
}

.rs-review-retry,
.rs-review-write-link {
  display: inline-block;
  margin-top: 8px;
  padding: 0;
  border: 0;
  background: none;
  color: var(--rs-red-deep);
  font-size: 12px;
  font-weight: 800;
  text-decoration: underline;
  text-underline-offset: 3px;
}

.rs-review-notes {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 12px;
  margin-top: 10px;
}

.rs-review-notes.is-single {
  grid-template-columns: 1fr;
}

.rs-review-card {
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  background: #f2eeeb;
  border-left: 2px solid var(--rs-red);
  padding: 10px 12px;
  color: #292629;
  transition: background 0.14s ease;
}

.rs-review-card:hover {
  background: #eae4df;
}

.rs-review-card blockquote {
  margin: 0;
  font-size: 13px;
  line-height: 1.55;
  word-break: keep-all;
}

.rs-review-card cite {
  display: flex;
  flex-direction: column;
  gap: 2px;
  font-style: normal;
  color: #615459;
  font-size: 11px;
  margin-top: 8px;
}

.rs-review-card cite strong {
  color: var(--rs-ink);
  font-size: 12px;
  font-weight: 800;
}

.rs-state-book {
  width: min(760px, calc(100% - 48px));
  margin: 36px auto 0;
}

.rs-state-card {
  background: var(--rs-paper);
  padding: 44px 40px;
  border-radius: 3px;
  box-shadow:
    0 0 0 6px #131315,
    0 0 0 7px #515155,
    0 22px 42px rgba(8, 8, 9, 0.72);
}

.rs-state-kicker {
  margin: 0;
  color: var(--rs-red-deep);
  font-size: 11px;
  font-weight: 800;
  letter-spacing: 0.12em;
}

.rs-state-card h1 {
  margin: 10px 0 12px;
  font-size: 28px;
  font-weight: 900;
  letter-spacing: -0.05em;
}

.rs-state-card p:not(.rs-state-kicker) {
  margin: 0;
  color: var(--rs-muted);
  font-size: 14px;
}

.rs-state-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  margin-top: 24px;
}

.rs-btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  min-height: 40px;
  padding: 0 16px;
  border: 1px solid #c9c6c1;
  border-radius: 2px;
  background: #fff;
  color: var(--rs-ink);
  font-size: 13px;
  font-weight: 800;
}

.rs-btn-primary {
  border-color: #19191b;
  background: #19191b;
  color: #fff;
}

.rs-btn-primary:hover {
  background: #2e2e32;
}

@media (max-width: 810px) {
  .rs-mast,
  .rs-book {
    width: calc(100% - 30px);
  }

  .rs-mast {
    min-height: 64px;
  }

  .rs-brand {
    font-size: 24px;
  }

  .rs-brand i {
    display: none;
  }

  .rs-index {
    gap: 12px;
    font-size: 12px;
  }

  .rs-book {
    grid-template-columns: 1fr;
    box-shadow:
      0 0 0 4px #131315,
      0 13px 32px rgba(8, 8, 9, 0.69);
  }

  .rs-page {
    padding: 20px 20px 18px;
  }

  .rs-left,
  .rs-right {
    background: var(--rs-paper);
    border-radius: 0;
  }

  .rs-left {
    border-right: 0;
    border-bottom: 1px solid #b7b5b0;
  }

  .rs-right::before {
    display: none;
  }

  .rs-cover {
    padding: 20px 0 17px;
  }

  .rs-cover h1 {
    font-size: 40px;
  }

  .rs-choices button {
    min-height: 42px;
  }

  .rs-map-area {
    height: 320px;
  }
}

@media (max-width: 440px) {
  .rs-mast,
  .rs-book {
    width: calc(100% - 20px);
  }

  .rs-page {
    padding: 16px;
  }

  .rs-status-stamp {
    width: 54px;
    height: 54px;
    font-size: 12px;
    right: 2px;
    bottom: 18px;
  }

  .rs-cover.has-stamp p {
    padding-right: 60px;
  }

  .rs-course-bib {
    min-width: 78px;
  }

  .rs-course-bib strong {
    font-size: 24px;
  }

  .rs-review-notes {
    grid-template-columns: 1fr;
    gap: 8px;
  }

  .rs-state-card {
    padding: 28px 22px;
  }
}
</style>
