import { afterEach, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import MarathonReviewSummary from '../MarathonReviewSummary.vue'

afterEach(() => vi.unstubAllGlobals())

it('automatically loads and displays the analysis once on mount', async () => {
  const request = vi.fn().mockResolvedValue(Response.json({
    reviewCount: 12, summary: '경치가 좋아요.', positivePoints: ['벚꽃'], negativePoints: ['주차'],
  }))
  vi.stubGlobal('fetch', request)
  const view = mount(MarathonReviewSummary, { props: { marathonId: 248 } })
  await view.vm.$nextTick()
  expect(view.text()).toContain('요약하고 있어요')
  expect(view.find('button').exists()).toBe(false)
  await flushPromises()
  expect(request).toHaveBeenCalledWith('/ai/marathons/248/reviews/summary', expect.objectContaining({ method: 'POST' }))
  expect(view.text()).toContain('12건')
  expect(view.text()).toContain('벚꽃')
  expect(view.text()).toContain('주차')
  expect(view.text()).toContain('경치가 좋아요.')
  expect(request).toHaveBeenCalledTimes(1)
})

it('allows retry after failure and handles reviews disappearing', async () => {
  vi.stubGlobal('fetch', vi.fn()
    .mockResolvedValueOnce(new Response('', { status: 502 }))
    .mockResolvedValueOnce(Response.json({ reviewCount: 0, summary: null })))
  const view = mount(MarathonReviewSummary, { props: { marathonId: 249 } })
  await flushPromises()
  expect(view.text()).toContain('다시 시도')
  await view.get('button').trigger('click')
  await flushPromises()
  expect(view.text()).toContain('요약할 수 있는 후기가 없어요')
})
