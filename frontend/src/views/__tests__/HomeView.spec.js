import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import HomeView from '../HomeView.vue'
import * as api from '../../services/api'

vi.mock('../../services/api', () => ({
  marathonOptionsRequest: vi.fn(),
}))

const RouterLinkStub = {
  name: 'RouterLink',
  props: ['to'],
  template: '<a :href="typeof to === \'string\' ? to : to.path"><slot /></a>',
}

const CoastIllustrationStub = {
  name: 'CoastIllustration',
  template: '<div class="coast-stub" />',
}

function createRaces(count, regionBuilder) {
  return Array.from({ length: count }, (_, idx) => {
    const id = idx + 1
    const month = String((idx % 12) + 1).padStart(2, '0')
    const day = String((idx % 28) + 1).padStart(2, '0')
    const location = regionBuilder ? regionBuilder(idx) : idx % 2 === 0 ? '서울 송파구' : '부산 해운대구'
    return {
      marathonId: id,
      name: `테스트 마라톤 ${id}`,
      eventDate: `2026-${month}-${day}`,
      location,
    }
  })
}

function mockReducedMotion(matches) {
  window.matchMedia = vi.fn().mockImplementation((query) => ({
    matches: query === '(prefers-reduced-motion: reduce)' ? matches : false,
    media: query,
    onchange: null,
    addListener: vi.fn(),
    removeListener: vi.fn(),
    addEventListener: vi.fn(),
    removeEventListener: vi.fn(),
    dispatchEvent: vi.fn(),
  }))
}

async function mountHome(races) {
  api.marathonOptionsRequest.mockResolvedValue(races)
  const wrapper = mount(HomeView, {
    global: {
      stubs: {
        RouterLink: RouterLinkStub,
        CoastIllustration: CoastIllustrationStub,
      },
    },
  })
  await flushPromises()
  return wrapper
}

describe('HomeView two-page spread pagination and 3D book page turn', () => {
  beforeEach(() => {
    vi.useFakeTimers()
    vi.clearAllMocks()
    mockReducedMotion(false)
  })

  afterEach(() => {
    vi.useRealTimers()
    vi.restoreAllMocks()
  })

  it('shows empty state with cover and hides pagination when there are 0 races', async () => {
    const wrapper = await mountHome([])

    expect(wrapper.find('.book-half-left .binding').exists()).toBe(true)
    expect(wrapper.find('.book-half-right .state-box').text()).toContain('등록된 대회가 없습니다.')
    expect(wrapper.find('.book-pagination').exists()).toBe(false)
    wrapper.unmount()
  })

  it.each([1, 5])('hides pagination when race count is %i (<= 5)', async (count) => {
    const wrapper = await mountHome(createRaces(count))

    expect(wrapper.find('.book-half-left .binding').exists()).toBe(true)
    expect(wrapper.findAll('.book-half-right .book-race-line')).toHaveLength(count)
    expect(wrapper.find('.book-pagination').exists()).toBe(false)
    wrapper.unmount()
  })

  it('flips from cover spread (5 races) to two-page spread (left 5 + right 5 = 10 races)', async () => {
    const wrapper = await mountHome(createRaces(15))

    // Spread 1: Left Cover + Right 5 races
    expect(wrapper.find('.book-half-left .binding').exists()).toBe(true)
    expect(wrapper.findAll('.book-half-right .book-race-line')).toHaveLength(5)
    expect(wrapper.find('.book-page-folio').text()).toContain('1 / 2 쪽')
    expect(wrapper.find('.book-nav-prev').attributes('disabled')).toBeDefined()

    // Turn to Spread 2
    await wrapper.find('.book-nav-next').trigger('click')
    expect(wrapper.find('.book-leaf').exists()).toBe(true)
    expect(wrapper.find('.book-turn-stage').classes()).toContain('dir-next')
    // Leaf back carries the new left page (races 6..10)
    expect(wrapper.findAll('.book-leaf-back .book-race-line')).toHaveLength(5)

    vi.advanceTimersByTime(660)
    await flushPromises()

    // Spread 2 settled: Left 5 races (6..10) + Right 5 races (11..15) = 10 races total
    expect(wrapper.find('.book-leaf').exists()).toBe(false)
    expect(wrapper.find('.book-half-left .binding').exists()).toBe(false)
    expect(wrapper.findAll('.book-half-left .book-race-line')).toHaveLength(5)
    expect(wrapper.findAll('.book-half-right .book-race-line')).toHaveLength(5)
    expect(wrapper.find('.book-half-left .book-race-line').attributes('href')).toBe('/marathons/6')
    expect(wrapper.find('.book-half-right .book-race-line').attributes('href')).toBe('/marathons/11')
    expect(wrapper.find('.book-page-folio').text()).toContain('2 / 2 쪽')
    expect(wrapper.find('.book-nav-next').attributes('disabled')).toBeDefined()

    // Turn back to Spread 1 -> cover returns on the left
    await wrapper.find('.book-nav-prev').trigger('click')
    expect(wrapper.find('.book-turn-stage').classes()).toContain('dir-prev')
    vi.advanceTimersByTime(660)
    await flushPromises()

    expect(wrapper.find('.book-half-left .binding').exists()).toBe(true)
    expect(wrapper.findAll('.book-half-right .book-race-line')).toHaveLength(5)
    expect(wrapper.find('.book-half-right .book-race-line').attributes('href')).toBe('/marathons/1')
    wrapper.unmount()
  })

  it('paginates 37 races into 5 spreads (5, 5+5, 5+5, 5+5, 2+end sheet) and supports direct page jumps', async () => {
    const wrapper = await mountHome(createRaces(37))

    expect(wrapper.findAll('.book-page-btn')).toHaveLength(5)
    expect(wrapper.find('.book-page-btn.is-current').attributes('aria-current')).toBe('page')

    // Jump directly to spread 5 (races 36, 37 on left; graceful end sheet on right)
    await wrapper.findAll('.book-page-btn')[4].trigger('click')
    expect(wrapper.find('.book-turn-stage').classes()).toContain('dir-next')
    vi.advanceTimersByTime(660)
    await flushPromises()

    expect(wrapper.findAll('.book-half-left .book-race-line')).toHaveLength(2)
    expect(wrapper.find('.book-half-left .book-race-line').attributes('href')).toBe('/marathons/36')
    expect(wrapper.find('.book-half-right .book-end-sheet').exists()).toBe(true)
    expect(wrapper.find('.book-page-folio').text()).toContain('5 / 5 쪽')

    // Jump back directly to spread 2 (races 6..10 on left, 11..15 on right)
    await wrapper.findAll('.book-page-btn')[1].trigger('click')
    expect(wrapper.find('.book-turn-stage').classes()).toContain('dir-prev')
    vi.advanceTimersByTime(660)
    await flushPromises()

    expect(wrapper.findAll('.book-half-left .book-race-line')).toHaveLength(5)
    expect(wrapper.findAll('.book-half-right .book-race-line')).toHaveLength(5)
    expect(wrapper.find('.book-page-folio').text()).toContain('2 / 5 쪽')
    wrapper.unmount()
  })

  it('displays at most 5 page numbers when there are many spreads', async () => {
    const wrapper = await mountHome(createRaces(72)) // 1 + ceil(67/10) = 8 spreads

    let labels = wrapper.findAll('.book-page-btn').map((b) => b.text())
    expect(labels).toEqual(['1', '2', '3', '4', '5'])

    await wrapper.findAll('.book-page-btn')[4].trigger('click')
    vi.advanceTimersByTime(660)
    await flushPromises()

    labels = wrapper.findAll('.book-page-btn').map((b) => b.text())
    expect(labels).toEqual(['3', '4', '5', '6', '7'])
    wrapper.unmount()
  })

  it('resets to cover spread (page 1) when region filter changes and preserves region across spreads', async () => {
    const races = createRaces(30, (idx) => (idx < 12 ? '서울 송파구' : '부산 해운대구'))
    const wrapper = await mountHome(races)

    // Go to spread 2 in 전체
    await wrapper.find('.book-nav-next').trigger('click')
    vi.advanceTimersByTime(660)
    await flushPromises()
    expect(wrapper.find('.book-page-folio').text()).toContain('2 / 4 쪽')

    // Click 서울 chip on spread 2's left page -> resets to spread 1 (12 races => 2 spreads)
    const seoulChip = wrapper.findAll('.home-chips button').find((b) => b.text() === '서울')
    await seoulChip.trigger('click')
    await flushPromises()

    expect(wrapper.find('.book-half-left .binding').exists()).toBe(true)
    expect(wrapper.find('.book-page-folio').text()).toContain('1 / 2 쪽')
    expect(wrapper.findAll('.book-half-right .book-race-line')).toHaveLength(5)

    // Turn to spread 2 while preserving 서울 filter (7 remaining => 5 on left, 2 on right)
    await wrapper.find('.book-nav-next').trigger('click')
    vi.advanceTimersByTime(660)
    await flushPromises()

    expect(wrapper.findAll('.book-half-left .book-race-line')).toHaveLength(5)
    expect(wrapper.findAll('.book-half-right .book-race-line')).toHaveLength(2)
    wrapper.unmount()
  })

  it('ignores rapid consecutive clicks while page turn animation is in progress', async () => {
    const wrapper = await mountHome(createRaces(37))

    await wrapper.find('.book-nav-next').trigger('click')
    expect(wrapper.find('.book-page-folio').text()).toContain('2 / 5 쪽')

    await wrapper.find('.book-nav-next').trigger('click')
    await wrapper.findAll('.book-page-btn')[4].trigger('click')
    expect(wrapper.find('.book-page-folio').text()).toContain('2 / 5 쪽')

    vi.advanceTimersByTime(660)
    await flushPromises()

    await wrapper.find('.book-nav-next').trigger('click')
    expect(wrapper.find('.book-page-folio').text()).toContain('3 / 5 쪽')
    wrapper.unmount()
  })

  it('skips animation when prefers-reduced-motion is enabled', async () => {
    mockReducedMotion(true)
    const wrapper = await mountHome(createRaces(25))

    await wrapper.find('.book-nav-next').trigger('click')
    expect(wrapper.find('.book-leaf').exists()).toBe(false)
    expect(wrapper.find('.book-page-folio').text()).toContain('2 / 3 쪽')
    expect(wrapper.find('.book-half-left .book-race-line').attributes('href')).toBe('/marathons/6')
    wrapper.unmount()
  })

  it('supports keyboard arrow navigation and horizontal touch swipe without breaking vertical scroll', async () => {
    const wrapper = await mountHome(createRaces(25))

    window.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowRight' }))
    await flushPromises()
    expect(wrapper.find('.book-page-folio').text()).toContain('2 / 3 쪽')

    vi.advanceTimersByTime(660)
    await flushPromises()

    window.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowLeft' }))
    await flushPromises()
    expect(wrapper.find('.book-page-folio').text()).toContain('1 / 3 쪽')

    vi.advanceTimersByTime(660)
    await flushPromises()

    // Vertical swipe does not turn page
    const stage = wrapper.find('.book-turn-stage')
    await stage.trigger('touchstart', { touches: [{ clientX: 200, clientY: 100 }] })
    await stage.trigger('touchend', { changedTouches: [{ clientX: 160, clientY: 260 }] })
    expect(wrapper.find('.book-page-folio').text()).toContain('1 / 3 쪽')

    // Horizontal swipe left turns to spread 2
    await stage.trigger('touchstart', { touches: [{ clientX: 240, clientY: 120 }] })
    await stage.trigger('touchend', { changedTouches: [{ clientX: 120, clientY: 130 }] })
    expect(wrapper.find('.book-page-folio').text()).toContain('2 / 3 쪽')

    wrapper.unmount()
  })
})
