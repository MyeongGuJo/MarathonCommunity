import { expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import { createMemoryHistory, createRouter } from 'vue-router'
import MarathonDetailView from '../MarathonDetailView.vue'
import MarathonReviewsView from '../MarathonReviewsView.vue'
import { marathonReviewsRequest, marathonReviewSummaryRequest } from '../../services/api'

vi.mock('../../services/api', () => ({
  marathonDetailRequest: async (id) => ({
    marathonId: Number(id), name: id + ' 대회', editionYear: Number(id), courses: [],
    status: id === '2026' ? 'FINISHED' : 'REGISTRATION_UNKNOWN',
    previousFinishedEdition: id === '2027' ? { marathonId: 2026, year: 2026 } : null,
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
  expect(wrapper.text()).toContain('지난 대회 리뷰 쓰러가기')
  expect(wrapper.text()).toContain('호숫길이 좋아요')
  expect(wrapper.text()).not.toContain('첫 후기를 남겨보세요')
  expect(wrapper.get('a[href*="/community/write"]').attributes('href')).toContain('marathonId=2026')
  expect(marathonReviewSummaryRequest).toHaveBeenCalledWith(2026)
  expect(marathonReviewsRequest).not.toHaveBeenCalled()
  await wrapper.get('.edition-links a').trigger('click')
  await flushPromises()
  expect(wrapper.get('.kicker').text()).toBe('2026')
  expect(wrapper.text()).toContain('리뷰 쓰기')
  expect(marathonReviewsRequest).toHaveBeenCalledWith(2026, 1)
  expect(wrapper.get('.edition-links a').attributes('href')).toBe('/marathons/2027')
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
