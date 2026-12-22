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

const EXPECTED_FIXED_REGIONS = [
  '지역',
  '서울',
  '경기',
  '인천',
  '강원',
  '충북',
  '충남',
  '대전',
  '세종',
  '전북',
  '전남',
  '광주',
  '경북',
  '경남',
  '대구',
  '울산',
  '부산',
  '제주',
]

function createRaces(count, customizer) {
  return Array.from({ length: count }, (_, idx) => {
    const id = idx + 1
    const month = String((idx % 12) + 1).padStart(2, '0')
    const day = String((idx % 28) + 1).padStart(2, '0')
    const base = {
      marathonId: id,
      name: `테스트 마라톤 ${String(id).padStart(2, '0')}`,
      eventDate: `2027-${month}-${day}`,
      location: idx % 2 === 0 ? '서울 송파구' : '경기도 수원시',
      courseTypes: ['FULL', 'HALF', '10K'],
    }
    return customizer ? { ...base, ...customizer(idx, base) } : base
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

describe('HomeView refactored layout: index tabs, 4+4 spreads, dual curls, milestone pagination', () => {
  beforeEach(() => {
    vi.useFakeTimers()
    vi.setSystemTime(new Date('2026-06-15T01:00:00Z')) // 2026-06-15 10:00 KST
    vi.clearAllMocks()
    mockReducedMotion(false)
  })

  afterEach(() => {
    vi.useRealTimers()
    vi.restoreAllMocks()
  })

  it('renders single-row index tabs including sort outside BookPageTurn with no extra meta strip', async () => {
    const wrapper = await mountHome(createRaces(15))

    expect(wrapper.find('.tabs-meta-strip').exists()).toBe(false)
    expect(wrapper.find('.index-tabs-bar .index-tab-search').exists()).toBe(true)
    expect(wrapper.find('.index-tabs-bar .index-tab-sort').exists()).toBe(true)
    expect(wrapper.find('.page-title-group').text()).toContain('마라톤 대회 색인')
    expect(wrapper.find('.page-count').text()).toBe('(15)')
    expect(wrapper.find('.course-pagination').exists()).toBe(true)
    expect(wrapper.find('.book-turn-stage .index-tabs-wrapper').exists()).toBe(false)
    expect(wrapper.find('.book-turn-stage .course-pagination').exists()).toBe(false)
    wrapper.unmount()
  })

  it('handles 0, 1, 5, 6, 15, and 16 races with 5 per page and zero duplication or missing items', async () => {
    // 0 races
    const w0 = await mountHome([])
    expect(w0.find('.page-state-box').text()).toContain('등록된 대회가 없습니다.')
    expect(w0.find('.course-pagination').exists()).toBe(false)
    w0.unmount()

    // 1 and 5 races: pagination hidden
    for (const count of [1, 5]) {
      const w = await mountHome(createRaces(count))
      expect(w.find('.book-half-left .binding').exists()).toBe(true)
      expect(w.findAll('.book-half-right .race-slot')).toHaveLength(count)
      expect(w.find('.course-pagination').exists()).toBe(false)
      w.unmount()
    }

    // 6 races: Spread 1 (5) + Spread 2 (1 left, 0 right)
    const w6 = await mountHome(createRaces(6))
    expect(w6.findAll('.milestone-node').map((n) => n.text())).toEqual(['01', '02'])
    await w6.find('.book-corner-next').trigger('click')
    vi.advanceTimersByTime(700)
    await flushPromises()
    expect(w6.findAll('.book-half-left .race-slot')).toHaveLength(1)
    expect(w6.find('.book-half-right .page-end-sheet').exists()).toBe(true)
    w6.unmount()

    // 15 races: Spread 1 (1..5) + Spread 2 (6..10 | 11..15)
    const w15 = await mountHome(
      createRaces(15, (idx) => ({ eventDate: `2027-01-${String(idx + 1).padStart(2, '0')}` })),
    )
    expect(w15.findAll('.milestone-node').map((n) => n.text())).toEqual(['01', '02'])
    const page1Ids = w15.findAll('.book-half-right .race-slot').map((el) => el.attributes('href'))
    expect(page1Ids).toEqual(['/marathons/1', '/marathons/2', '/marathons/3', '/marathons/4', '/marathons/5'])

    await w15.find('.book-corner-next').trigger('click')
    vi.advanceTimersByTime(700)
    await flushPromises()
    const page2Left = w15.findAll('.book-half-left .race-slot').map((el) => el.attributes('href'))
    const page2Right = w15.findAll('.book-half-right .race-slot').map((el) => el.attributes('href'))
    expect(page2Left).toEqual(['/marathons/6', '/marathons/7', '/marathons/8', '/marathons/9', '/marathons/10'])
    expect(page2Right).toEqual(['/marathons/11', '/marathons/12', '/marathons/13', '/marathons/14', '/marathons/15'])
    w15.unmount()

    // 16 races: 3 spreads (5, 5+5, 1+0)
    const w16 = await mountHome(
      createRaces(16, (idx) => ({ eventDate: `2027-01-${String(idx + 1).padStart(2, '0')}` })),
    )
    expect(w16.findAll('.milestone-node').map((n) => n.text())).toEqual(['01', '02', '03'])
    await w16.findAll('.milestone-node')[2].trigger('click')
    vi.advanceTimersByTime(700)
    await flushPromises()
    expect(w16.findAll('.book-half-left .race-slot').map((el) => el.attributes('href'))).toEqual(['/marathons/16'])
    expect(w16.find('.book-half-right .page-end-sheet').exists()).toBe(true)
    w16.unmount()
  })

  it('always renders fixed 17 provinces in order and normalizes full province names', async () => {
    const wrapper = await mountHome([
      { marathonId: 1, name: '경기도 수원 마라톤', eventDate: '2026-07-01', location: '경기도 수원시', courseTypes: ['10K'] },
      { marathonId: 2, name: '충청북도 청주 마라톤', eventDate: '2026-07-02', location: '충청북도 청주시', courseTypes: ['HALF'] },
    ])

    const regionOptions = wrapper.findAll('select[aria-label="지역 필터"] option').map((o) => o.text())
    expect(regionOptions).toEqual(EXPECTED_FIXED_REGIONS)

    await wrapper.find('select[aria-label="지역 필터"]').setValue('경기')
    expect(wrapper.find('.page-count').text()).toBe('(1)')
    expect(wrapper.find('.slot-name').text()).toBe('경기도 수원 마라톤')

    await wrapper.find('select[aria-label="지역 필터"]').setValue('충북')
    expect(wrapper.find('.page-count').text()).toBe('(1)')
    expect(wrapper.find('.slot-name').text()).toBe('충청북도 청주 마라톤')
    wrapper.unmount()
  })

  it('shows/hides dual bottom page curls properly and turns pages on click', async () => {
    const wrapper = await mountHome(createRaces(12))

    // Spread 1: prev curl hidden, next curl visible
    expect(wrapper.find('.book-corner-prev').exists()).toBe(false)
    expect(wrapper.find('.book-corner-next').exists()).toBe(true)

    // Click right bottom curl -> Spread 2 (last page)
    await wrapper.find('.book-corner-next').trigger('click')
    expect(wrapper.find('.book-leaf').exists()).toBe(true)
    expect(wrapper.find('.book-turn-stage').classes()).toContain('dir-next')
    vi.advanceTimersByTime(700)
    await flushPromises()

    // Spread 2 (last): prev curl visible, next curl hidden
    expect(wrapper.find('.book-corner-prev').exists()).toBe(true)
    expect(wrapper.find('.book-corner-next').exists()).toBe(false)

    // Click left bottom curl -> back to Spread 1 (cover returns)
    await wrapper.find('.book-corner-prev').trigger('click')
    expect(wrapper.find('.book-turn-stage').classes()).toContain('dir-prev')
    vi.advanceTimersByTime(700)
    await flushPromises()

    expect(wrapper.find('.book-half-left .binding').exists()).toBe(true)
    expect(wrapper.find('.book-corner-prev').exists()).toBe(false)
    wrapper.unmount()
  })

  it('slides milestone pagination window across 10 pages with max 5 nodes and skips animation on active click', async () => {
    // 10 pages = 5 + 9 * 10 = 95 races
    const wrapper = await mountHome(createRaces(95))

    const getNodes = () => wrapper.findAll('.milestone-node').map((n) => n.text())

    // Page 1 -> 01..05
    expect(getNodes()).toEqual(['01', '02', '03', '04', '05'])
    expect(wrapper.find('.milestone-node.is-current').attributes('aria-current')).toBe('page')
    expect(wrapper.find('.milestone-prev').attributes('disabled')).toBeDefined()

    // Clicking active page 01 does NOT animate
    await wrapper.find('.milestone-node.is-current').trigger('click')
    expect(wrapper.find('.book-leaf').exists()).toBe(false)

    // Jump to page 4 -> window shifts to 02..06
    await wrapper.findAll('.milestone-node')[3].trigger('click')
    expect(wrapper.find('.book-turn-stage').classes()).toContain('dir-next')
    vi.advanceTimersByTime(700)
    await flushPromises()
    expect(getNodes()).toEqual(['02', '03', '04', '05', '06'])

    // Jump to page 5 -> window shifts to 03..07
    await wrapper.findAll('.milestone-node')[3].trigger('click')
    vi.advanceTimersByTime(700)
    await flushPromises()
    expect(getNodes()).toEqual(['03', '04', '05', '06', '07'])

    // Jump forward to page 7 -> window shifts to 05..09, then to page 9 -> 06..10
    await wrapper.findAll('.milestone-node')[4].trigger('click')
    vi.advanceTimersByTime(700)
    await flushPromises()
    expect(getNodes()).toEqual(['05', '06', '07', '08', '09'])

    await wrapper.findAll('.milestone-node')[4].trigger('click')
    vi.advanceTimersByTime(700)
    await flushPromises()
    expect(getNodes()).toEqual(['06', '07', '08', '09', '10'])

    // Click page 10 -> next arrow disabled
    await wrapper.findAll('.milestone-node')[4].trigger('click')
    vi.advanceTimersByTime(700)
    await flushPromises()
    expect(wrapper.find('.milestone-next').attributes('disabled')).toBeDefined()
    wrapper.unmount()
  })

  it('orders previous year ratings ahead of unrated races, then by date', async () => {
    const wrapper = await mountHome([
      { marathonId: 1, name: '미평가', eventDate: '2026-06-20' },
      { marathonId: 2, name: '가', eventDate: '2026-07-01', previousYearRating: 3.7 },
      { marathonId: 3, name: '나', eventDate: '2026-09-01', previousYearRating: 4.5 },
    ])
    await wrapper.get('select[aria-label="정렬 기준"]').setValue('rating')
    expect(wrapper.findAll('.slot-name').map(n => n.text())).toEqual(['나', '가', '미평가'])
    wrapper.unmount()
  })

  it('orders upcoming races and filters registrations by deadline', async () => {
    const wrapper = await mountHome([
      { marathonId: 1, name: '가', eventDate: '2026-08-01', regStartDate: '2026-06-01', status: 'REGISTRATION_LAST_DAY', regEndDate: '2026-06-15' },
      { marathonId: 2, name: '나', eventDate: '2026-07-01', regStartDate: '2026-06-01', status: 'REGISTRATION_CLOSING_SOON', regEndDate: '2026-06-18' },
      { marathonId: 3, name: '다', eventDate: '2026-09-01', status: 'REGISTRATION_UPCOMING', regStartDate: '2026-07-01' },
    ])
    const names = () => wrapper.findAll('.slot-name').map((n) => n.text())
    expect(names()).toEqual(['나', '가', '다'])
    const schedule = wrapper.find('select[aria-label="대회 일정 필터"]')
    await schedule.setValue('open')
    await wrapper.find('select[aria-label="정렬 기준"]').setValue('deadline')
    expect(names()).toEqual(['가', '나'])
    await schedule.setValue('waiting')
    expect(names()).toEqual(['다'])
    wrapper.unmount()
  })

  it('supports combined search, distance OR, KST schedule, sort, and reset cleanly', async () => {
    const wrapper = await mountHome([
      { marathonId: 1, name: '2026 서울 마라톤', eventDate: '2026-06-15', status: 'RACE_DAY', location: '서울', courseTypes: ['FULL', 'HALF'] },
      { marathonId: 2, name: 'Busan Night Run', eventDate: '2026-06-14', location: '부산', courseTypes: ['5K', '10K'] },
      { marathonId: 3, name: '날짜 미정 대회', eventDate: null, location: '서울', courseTypes: [] },
    ])

    const schedule = wrapper.find('select[aria-label="대회 일정 필터"]')
    expect(schedule.element.value).toBe('upcoming')
    expect(wrapper.find('.slot-status').text()).toBe('대회 당일')
    await schedule.setValue('all')
    // Search ignores whitespace and case
    await wrapper.find('.search-input').setValue('서울마라톤')
    expect(wrapper.find('.page-count').text()).toBe('(1)')
    await wrapper.find('.search-clear').trigger('click')
    expect(wrapper.find('.page-count').text()).toBe('(3)')

    // Multi-select distance OR
    await wrapper.find('.course-trigger').trigger('click')
    const checkboxes = wrapper.findAll('.course-popover input[type="checkbox"]')
    await checkboxes[3].setValue(true) // 10K
    await checkboxes[4].setValue(true) // 5K
    expect(wrapper.find('.page-count').text()).toBe('(1)')
    expect(wrapper.find('.slot-name').text()).toBe('Busan Night Run')

    // Reset restores the default schedule
    await wrapper.find('.index-tab-reset').trigger('click')
    expect(schedule.element.value).toBe('upcoming')

    // Schedule upcoming includes KST today (2026-06-15) and excludes past & null
    await wrapper.find('select[aria-label="대회 일정 필터"]').setValue('upcoming')
    expect(wrapper.findAll('.slot-name').map((n) => n.text())).toEqual(['2026 서울 마라톤'])

    // Include all dates to check missing dates sort last
    await wrapper.find('.index-tab-reset').trigger('click')
    await schedule.setValue('all')
    await wrapper.find('select[aria-label="정렬 기준"]').setValue('date-desc')
    expect(wrapper.findAll('.slot-name').map((n) => n.text())).toEqual([
      '2026 서울 마라톤',
      'Busan Night Run',
      '날짜 미정 대회',
    ])

    expect(api.marathonOptionsRequest).toHaveBeenCalledTimes(1)
    wrapper.unmount()
  })
})
