import { expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import { createMemoryHistory, createRouter } from 'vue-router'
import MarathonDetailView from '../MarathonDetailView.vue'
import MarathonReviewsView from '../MarathonReviewsView.vue'
import { marathonReviewsRequest, marathonReviewSummaryRequest } from '../../services/api'

vi.mock('../../services/verificationApi', () => ({
  fetchMyMarathonVerification: async () => ({ verified: false }),
}))

vi.mock('../../services/api', () => ({
  authState: { member: null },
  marathonDetailRequest: async (id) => ({
    marathonId: Number(id), name: id + ' 대회', editionYear: Number(id), courses: [],
    editions: id === '2028' ? [] : [
      { marathonId: 2027, year: 2027 }, { marathonId: 13, year: 2024 },
      { marathonId: 2026, year: 2026 }, { marathonId: 14, year: 2025 },
    ],
    status: id === '2026' ? 'FINISHED' : 'REGISTRATION_UNKNOWN',
    previousFinishedEdition: id === '2027' ? { marathonId: 2026, year: 2026 }
      : id === '2026' ? { marathonId: 2025, year: 2025 } : null,
    reviewStats: [{ courseType: 'ALL', reviewCount: 6, ratingCount: 6, beginner: 4, personalBest: 4.7, scenery: 4.5 }],
    previousReviewStats: [{ courseType: 'ALL', reviewCount: 6, ratingCount: 0 }],
    previousEdition: id === '2027' ? { marathonId: 2026, year: 2026 } : null,
    nextEdition: id === '2026' ? { marathonId: 2027, year: 2027 } : null,
  }),
  marathonReviewsRequest: vi.fn(async () => ({ totalCount: 0, posts: [] })),
  marathonReviewSummaryRequest: vi.fn(async () => ({
    reviewCount: 6, summary: '호숫길이 좋아요', positivePoints: [], negativePoints: [],
  })),
}))
vi.mock('../../services/publishedCourses', () => ({
  loadPublishedCourseCatalog: async () => ({}),
  matchPublishedCourse: () => null,
}))

it('navigates between editions without inventing an event date', async () => {
  const router = createRouter({
    history: createMemoryHistory(),
    routes: [
      { path: '/marathons/:id', component: MarathonDetailView },
      { path: '/:pathMatch(.*)*', component: { template: '<div />' } },
    ],
  })
  await router.push('/marathons/2027')
  const wrapper = mount(MarathonDetailView, { global: { plugins: [router] } })
  await flushPromises()
  expect(wrapper.get('.kicker').text()).toBe('2027')
  expect(wrapper.get('.race-badge').text()).toBe('접수 일정 미정')
  expect(wrapper.get('.reg-value').text()).toBe('접수 시작일 미정')
  expect(wrapper.find('.review-heading').exists()).toBe(false)
  expect(wrapper.find('.verification-box').exists()).toBe(false)
  expect(wrapper.text()).not.toContain('뛰어본 사람들')
  expect(wrapper.text()).toContain('2026년, 먼저 달린 사람들')
  expect(wrapper.text()).toContain('지난 대회 리뷰 쓰러가기')
  expect(wrapper.get('.summary-heading').text()).toContain('2026년 AI 리뷰 요약')
  expect(wrapper.text()).not.toContain('요약 보기')
  expect(wrapper.text()).toContain('호숫길이 좋아요')
  expect(wrapper.text()).not.toContain('첫 후기를 남겨보세요')
  expect(wrapper.get('a[href*="/community/write"]').attributes('href')).toContain('marathonId=2026')
  expect(marathonReviewSummaryRequest).toHaveBeenCalledWith(2026)
  expect(marathonReviewsRequest).not.toHaveBeenCalled()
  expect(wrapper.findAll('.edition-timeline .year').map(tab => tab.text()))
    .toEqual(['2024', '2025', '2026', '2027'])
  expect(wrapper.get('.edition-timeline [aria-current="page"]').text()).toBe('2027')
  expect(wrapper.get('.edition-timeline a').attributes('href')).toBe('/marathons/13')
  await wrapper.get('.edition-timeline a[href="/marathons/2026"]').trigger('click')
  await flushPromises()
  expect(wrapper.get('.kicker').text()).toBe('2026')
  expect(wrapper.find('.verification-box').exists()).toBe(true)
  expect(wrapper.get('.review-heading').text()).toContain('뛰어본 사람들')
  expect(wrapper.text()).not.toContain('2025년, 먼저 달린 사람들')
  expect(wrapper.text()).not.toContain('이번 회차 참가자 평가')
  expect(wrapper.findAll('a[href="/marathons/2026/reviews"]')).toHaveLength(1)
  expect(wrapper.text().indexOf('뛰어본 사람들')).toBeLessThan(wrapper.text().indexOf('입문자 만족도'))
  expect(wrapper.text()).toContain('리뷰 쓰기')
  expect(marathonReviewsRequest).toHaveBeenCalledWith(2026, 1)
  expect(wrapper.get('.edition-timeline [aria-current="page"]').text()).toBe('2026')
  expect(wrapper.get('.edition-timeline a[href="/marathons/2027"]').text()).toBe('2027')
  wrapper.unmount()
})

it.each([MarathonDetailView, MarathonReviewsView])('hides review actions when no edition is finished', async (view) => {
  const router = createRouter({
    history: createMemoryHistory(),
    routes: [{ path: '/marathons/:id', component: view }, { path: '/:pathMatch(.*)*', component: view }],
  })
  await router.push('/marathons/2028')
  const wrapper = mount(view, { global: { plugins: [router] } })
  await flushPromises()
  expect(wrapper.find('.edition-timeline').exists()).toBe(false)
  expect(wrapper.text()).toContain('종료된 이전 대회가 없어요')
  expect(wrapper.find('a[href*="/community/write"]').exists()).toBe(false)
  wrapper.unmount()
})

it('loads the last finished edition when visiting future reviews directly', async () => {
  const router = createRouter({
    history: createMemoryHistory(),
    routes: [{ path: '/marathons/:id/reviews', component: MarathonReviewsView },
      { path: '/:pathMatch(.*)*', component: MarathonReviewsView }],
  })
  await router.push('/marathons/2027/reviews')
  const wrapper = mount(MarathonReviewsView, { global: { plugins: [router] } })
  await flushPromises()
  expect(marathonReviewsRequest).toHaveBeenLastCalledWith(2026, 1)
  expect(wrapper.get('a[href*="/community/write"]').attributes('href')).toContain('marathonId=2026')
  expect(wrapper.text()).toContain('2026년 대회 리뷰')
  wrapper.unmount()
})
