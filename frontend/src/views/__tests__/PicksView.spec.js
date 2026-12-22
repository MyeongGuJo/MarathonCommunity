import { beforeEach, afterEach, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import { createMemoryHistory, createRouter } from 'vue-router'
import PicksView from '../PicksView.vue'
import { authState, marathonPicksRequest, runningPreferencesRequest } from '../../services/api'

vi.mock('../../services/api', () => ({
  authState: {}, marathonPicksRequest: vi.fn(), runningPreferencesRequest: vi.fn(),
}))

const races = [1, 2, 3].map(id => ({
  marathonId: id, name: '대회 ' + id, courseId: id + 10, courseType: '10K',
  startDate: '2027-03-21', region: '서울', price: id === 1 ? 0 : null, status: 'REGISTRATION_OPEN',
  match: { rating: id === 3 ? null : { sourceId: id + 20, year: 2025, courseType: 'ALL',
    ratingCount: 3, beginner: 4.5, personalBest: 4, scenery: 3.8 } },
}))
let wrapper
async function render(path = '/picks') {
  const router = createRouter({ history: createMemoryHistory(), routes: [
    { path: '/:pathMatch(.*)*', component: PicksView },
  ] })
  await router.push(path)
  wrapper = mount(PicksView, { global: { plugins: [router], stubs: { CoastIllustration: true } } })
  await flushPromises()
}
beforeEach(() => {
  vi.resetAllMocks()
  authState.member = null
  marathonPicksRequest.mockResolvedValue(races)
})
afterEach(() => wrapper.unmount())

it('비회원도 목표를 바꾸고 같은 후보를 추가 조회 없이 비교한다', async () => {
  await render()
  await wrapper.findAll('.goals button')[2].trigger('click')
  await flushPromises()
  expect(marathonPicksRequest.mock.lastCall[0].priority).toBe('SCENERY')
  expect(wrapper.get('.pick').attributes('href')).toBe('/marathons/1?courseId=11')
  await wrapper.get('.action').trigger('click')
  await flushPromises()
  expect(marathonPicksRequest).toHaveBeenCalledTimes(2)
  expect(wrapper.get('.highlight').text()).toContain('풍경 즐기기')
  expect(wrapper.get('table').text()).toContain('2025년 대회 전체 평가 3건')
  expect(wrapper.get('table').text()).toContain('평가 없음')
  expect(wrapper.get('.action').attributes('href')).toBe('/marathons/21/reviews')
  expect(runningPreferencesRequest).not.toHaveBeenCalled()
  await wrapper.get('.back').trigger('click')
  await flushPromises()
  expect(wrapper.get('.goals [aria-pressed="true"]').text()).toBe('풍경 즐기기')
  expect(marathonPicksRequest).toHaveBeenCalledTimes(2)
})

it('회원의 저장 조건으로 시작하고 빈 결과를 초기화한다', async () => {
  authState.member = { id: 3 }
  runningPreferencesRequest.mockResolvedValue({ goal: 'RECORD', preferredRegion: '수도권', courseType: '10K' })
  marathonPicksRequest.mockResolvedValueOnce([]).mockResolvedValueOnce([races[0]])
  await render()
  expect(marathonPicksRequest.mock.lastCall[0]).toEqual({ priority: 'PERSONAL_BEST', region: '수도권', course: '10K' })
  await wrapper.get('[role=status] button').trigger('click')
  await flushPromises()
  expect(marathonPicksRequest.mock.lastCall[0]).toEqual({ priority: 'PERSONAL_BEST', region: '', course: '' })
  expect(wrapper.get('.action').text()).toContain('상세')
})

it('비교 주소를 열고 요청 실패 후 재시도한다', async () => {
  marathonPicksRequest.mockRejectedValueOnce(new Error())
  await render('/picks?compare=1&goal=TRAVEL&region=서울')
  await wrapper.get('[role=alert] button').trigger('click')
  await flushPromises()
  expect(wrapper.get('.highlight').text()).toContain('풍경 즐기기')
})
