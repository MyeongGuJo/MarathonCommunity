import { expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import { createMemoryHistory, createRouter } from 'vue-router'
import MarathonDetailView from '../MarathonDetailView.vue'

vi.mock('../../services/api', () => ({
  marathonDetailRequest: async (id) => ({
    marathonId: Number(id), name: id + ' 대회', editionYear: Number(id), courses: [],
    previousEdition: id === '2027' ? { marathonId: 2026, year: 2026 } : null,
    nextEdition: id === '2026' ? { marathonId: 2027, year: 2027 } : null,
  }),
  marathonReviewsRequest: async () => ({ totalCount: 0, posts: [] }),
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
  await wrapper.get('.edition-links a').trigger('click')
  await flushPromises()
  expect(wrapper.get('.kicker').text()).toBe('2026')
  expect(wrapper.get('.edition-links a').attributes('href')).toBe('/marathons/2027')
  wrapper.unmount()
})
