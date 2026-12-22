import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import AIChatView from '../AIChatView.vue'
import * as api from '../../services/api'

vi.mock('../../services/api', () => ({
  authState: { member: null },
  runningPreferencesRequest: vi.fn(),
  chatHistoryRequest: vi.fn().mockResolvedValue([]),
  marathonChatRequest: vi.fn(),
}))

const RouterLinkStub = {
  name: 'RouterLink',
  props: ['to'],
  template: '<a :href="typeof to === \'string\' ? to : to.path"><slot /></a>',
}

function mountView() {
  return mount(AIChatView, {
    global: {
      stubs: {
        RouterLink: RouterLinkStub,
      },
    },
  })
}

describe('AIChatView', () => {
  beforeEach(() => {
    window.sessionStorage.clear()
    document.title = '런슐랭'
    vi.clearAllMocks()
  })

  afterEach(() => {
    vi.restoreAllMocks()
  })

  it('비교표의 대회를 새 대화로 한 번만 전송한다', async () => {
    const pickComparison = { message: '세 대회 비교해 줘', ids: [7, 2, 4] }
    window.history.replaceState({ pickComparison }, '')
    api.marathonChatRequest.mockResolvedValueOnce({ answer: '비교 완료', recommendations: [] })
    const wrapper = mountView()
    await flushPromises()
    expect(api.marathonChatRequest).toHaveBeenCalledWith(pickComparison.message, undefined, false, pickComparison.ids)
    expect(window.history.state.pickComparison).toBeNull()
    wrapper.unmount()
    const restored = mountView()
    await flushPromises()
    expect(api.marathonChatRequest).toHaveBeenCalledTimes(1)
    expect(restored.text()).toContain('비교 완료')
    restored.unmount()
  })

  it('sets page title, renders initial guide UI, and disables submit for blank input', async () => {
    const wrapper = mountView()

    expect(document.title).toBe('런슐랭 가이드')
    expect(wrapper.find('h1').text()).toBe('런슐랭 가이드')
    expect(wrapper.find('#chat-title').text()).toBe('가이드에게 물어보기')
    expect(wrapper.find('.rg-status-pill').text()).toBe('새 대화')

    const submitButton = wrapper.find('.rg-composer button[type="submit"]')
    expect(submitButton.attributes('disabled')).toBeDefined()

    await wrapper.find('textarea').setValue('    ')
    expect(submitButton.attributes('disabled')).toBeDefined()

    wrapper.unmount()
    expect(document.title).toBe('런슐랭')
  })

  it('fills textarea when clicking an example question without auto-submitting', async () => {
    const wrapper = mountView()

    await wrapper.find('.rg-examples button').trigger('click')

    expect(wrapper.find('textarea').element.value).toBe('부산에서 하는 마라톤')
    expect(api.marathonChatRequest).not.toHaveBeenCalled()
    expect(wrapper.find('.rg-composer button[type="submit"]').attributes('disabled')).toBeUndefined()
  })

  it('shows supporting opinions, caveats and unconfirmed preferences on recommendation cards', async () => {
    api.marathonChatRequest.mockResolvedValue({
      answer: '풍경을 추천해요.', recommendations: [], appliedCriteria: { region: '경주' },
      reviewRecommendations: [{ marathonId: 248, name: '벚꽃 마라톤', reviewCount: 12,
        sourceId: 147, sourceYear: 2025, status: 'REGISTRATION_UPCOMING',
        reasons: ['풍경이 아름다워요'], cautions: ['주차 혼잡'], unconfirmed: ['급수'] }],
    })
    const wrapper = mountView()
    await wrapper.get('textarea').setValue('경주에서 풍경과 급수가 좋은 대회')
    await wrapper.get('form.rg-composer').trigger('submit')
    await flushPromises()
    expect(wrapper.get('#results-title').text()).toBe('후기 기반 추천')
    const card = wrapper.get('.rg-review')
    expect(card.text()).toContain('풍경이 아름다워요')
    expect(card.text()).toContain('주차 혼잡')
    expect(card.text()).toContain('급수')
    expect(card.get('a').attributes('href')).toBe('/marathons/248')
    expect(card.text()).toContain('2025년 후기 12건')
    expect(card.text()).toContain('접수 예정')
    expect(card.findAll('a')[1].attributes('href')).toBe('/marathons/147/reviews')
    wrapper.unmount()
  })

  it('distinguishes missing review evidence from no matching races', async () => {
    api.marathonChatRequest.mockResolvedValue({
      answer: '근거가 부족해요.', recommendations: [], reviewRecommendations: [],
    })
    const wrapper = mountView()
    await wrapper.get('textarea').setValue('주차하기 편한 대회 추천')
    await wrapper.get('form.rg-composer').trigger('submit')
    await flushPromises()
    expect(wrapper.get('.rg-empty').text()).toContain('근거를 찾지 못했어요')
    wrapper.unmount()
  })

  it.runIf(process.env.LIVE_COMPARISON)('renders the live comparison response with historical review links', async () => {
    const { readFileSync } = await import('node:fs')
    api.marathonChatRequest.mockResolvedValue(JSON.parse(readFileSync(process.env.LIVE_COMPARISON, 'utf8')))
    const wrapper = mountView()
    await wrapper.get('textarea').setValue('경주 벚꽃 마라톤과 대한경제 마라톤 비교해줘')
    await wrapper.get('form.rg-composer').trigger('submit')
    await flushPromises()
    const table = wrapper.get('.rg-compare table')
    expect(table.findAll('thead a').map(a => a.attributes('href'))).toEqual(['/marathons/568', '/marathons/249'])
    expect(table.findAll('.rg-detail-link').map(a => a.attributes('href'))).toEqual(['/marathons/248/reviews', '/marathons/249/reviews'])
    expect(table.get('.rg-compare-count').text()).toContain('2026년 16건')
    expect(table.get('.rg-compare-count').text()).toContain('9건')
    expect(table.text()).toContain('60,000원')
    wrapper.unmount()
  })

  it('compares races by course and topic, keeping missing prices and reviews distinct', async () => {
    api.marathonChatRequest.mockResolvedValue({
      answer: '두 대회를 비교했어요.', recommendations: [],
      reviewCards: [
        { marathon: { marathonId: 248, name: '벚꽃 마라톤' },
          courses: [{ courseType: '10K', price: 0 }], topics: { 주차: '의견 혼재' },
          reviews: { reviewCount: 12, positivePoints: ['주차 공간'], negativePoints: ['주차 대기'] } },
        { marathon: { marathonId: 250, name: '목포 마라톤' },
          courses: [{ courseType: '10K', price: null }], topics: {}, reviews: { reviewCount: 0 } },
      ],
    })
    const wrapper = mountView()
    await wrapper.get('textarea').setValue('벚꽃 마라톤과 목포 마라톤 비교')
    await wrapper.get('form.rg-composer').trigger('submit')
    await flushPromises()
    expect(wrapper.get('#results-title').text()).toBe('대회 비교')
    const table = wrapper.get('.rg-compare')
    expect(table.findAll('thead a').map(a => a.attributes('href'))).toEqual(['/marathons/248', '/marathons/250'])
    expect(table.text()).toContain('무료')
    expect(table.text()).toContain('참가비 미등록')
    expect(table.text()).toContain('의견 혼재')
    expect(table.text()).toContain('정보 부족')
    expect(table.text()).toContain('후기 없음')
    wrapper.unmount()
    const restored = mountView()
    await flushPromises()
    expect(restored.get('.rg-compare').text()).toContain('주차 대기')
    restored.unmount()
  })

  it('shows the review card and restores it without a second request', async () => {
    api.marathonChatRequest.mockResolvedValue({
      answer: '후기를 확인했어요.',
      recommendations: [],
      reviewCards: [{
        marathon: { marathonId: 248, name: '경주 벚꽃 마라톤', eventDate: '2026-04-02' },
        reviews: { reviewCount: 12, summary: '경관이 좋아요.', positivePoints: ['벚꽃길'], negativePoints: ['주차 혼잡'] },
      }],
    })
    const wrapper = mountView()
    await wrapper.get('textarea').setValue('경주 벚꽃 마라톤 후기 어때?')
    await wrapper.get('form.rg-composer').trigger('submit')
    await flushPromises()
    expect(wrapper.get('#results-title').text()).toBe('AI 리뷰 요약')
    expect(wrapper.get('.rg-status-pill').text()).toContain('12건')
    const card = wrapper.get('.rg-review')
    expect(card.text()).toContain('경관이 좋아요.')
    expect(card.text()).toContain('벚꽃길')
    expect(card.text()).toContain('주차 혼잡')
    expect(card.find('a[href="/marathons/248"]').exists()).toBe(true)
    expect(card.find('a[href="/marathons/248/reviews"]').exists()).toBe(true)
    wrapper.unmount()
    const restored = mountView()
    await flushPromises()
    expect(restored.get('.rg-review').text()).toContain('경주 벚꽃 마라톤')
    expect(api.marathonChatRequest).toHaveBeenCalledTimes(1)
    restored.unmount()
  })

  it.each([
    [{ reviewCount: 0 }, null, '아직 분석할 러너 후기가 없어요.'],
    [null, '요약 조회 실패', '요약 조회 실패'],
  ])('distinguishes empty reviews from errors (%j)', async (reviews, message, expected) => {
    api.marathonChatRequest.mockResolvedValue({
      answer: '조회 결과', recommendations: [],
      reviewCards: [{ marathon: { marathonId: 250, name: '목포 마라톤' }, reviews, message }],
    })
    const wrapper = mountView()
    await wrapper.get('textarea').setValue('목포 마라톤 후기')
    await wrapper.get('form.rg-composer').trigger('submit')
    await flushPromises()
    expect(wrapper.get('.rg-review').text()).toContain(expected)
    expect(wrapper.get('.rg-review').text()).not.toContain('좋았던 점')
    wrapper.unmount()
  })

  it('renders course-level cards and detail links when courseType criteria is present', async () => {
    api.marathonChatRequest.mockResolvedValue({
      answer: '부산 5만 원 이하 하프 대회를 찾았어요.',
      appliedCriteria: { region: '부산', courseType: 'HALF', priceTo: 50000 },
      recommendations: [
        {
          marathonId: 12,
          name: '2026 부산 바다 마라톤',
          region: '부산',
          startDate: '2026-10-25',
          courseId: 101,
          courseName: '하프',
          courseType: 'HALF',
          price: 45000,
        },
        {
          marathonId: 15,
          name: '제28회 부산 국제 마라톤',
          region: '부산',
          startDate: '2026-11-15',
          courseId: 102,
          courseName: '하프',
          courseType: 'HALF',
          price: 50000,
        },
      ],
    })

    const wrapper = mountView()
    await wrapper.find('textarea').setValue('부산에서 5만 원 이하 하프')
    await wrapper.find('form.rg-composer').trigger('submit')
    await flushPromises()

    expect(wrapper.find('.rg-status-pill').text()).toBe('2건')
    expect(wrapper.find('.rg-results-head small').text()).toBe('부산 · 하프 · 최대 50,000원')

    const cards = wrapper.findAll('.rg-card-list .rg-guide-card')
    expect(cards).toHaveLength(2)
    expect(cards[0].classes()).toContain('rg-featured')
    expect(cards[0].find('.rg-tag').text()).toBe('가이드 추천 · 하프')
    expect(cards[0].find('.rg-price').text()).toBe('45,000원')
    expect(cards[0].find('.rg-detail-link').attributes('href')).toBe('/marathons/12')
    expect(cards[1].find('.rg-detail-link').attributes('href')).toBe('/marathons/15')
  })

  it('renders marathon-level cards without single-course price when no course or price filter is applied', async () => {
    api.marathonChatRequest.mockResolvedValue({
      answer: '부산에서 열리는 마라톤 1곳을 찾았어요.',
      appliedCriteria: { region: '부산', courseType: null, priceFrom: null, priceTo: null },
      recommendations: [
        {
          marathonId: 20,
          name: '2026 부산 브릿지 마라톤',
          region: '부산',
          startDate: '2026-12-06',
          courseId: 201,
          courseName: '10K',
          courseType: '10K',
          price: 60000,
        },
      ],
    })

    const wrapper = mountView()
    await wrapper.find('textarea').setValue('부산에서 하는 마라톤')
    await wrapper.find('form.rg-composer').trigger('submit')
    await flushPromises()

    const card = wrapper.find('.rg-card-list .rg-guide-card')
    expect(card.find('.rg-tag').text()).toBe('가이드 추천')
    expect(card.find('.rg-price').exists()).toBe(false)
    expect(card.find('.rg-detail-link').text()).toContain('전체 종목·상세 보기')
    expect(card.find('.rg-detail-link').attributes('href')).toBe('/marathons/20')
  })

  it('shows free price label when priceTo is 0', async () => {
    api.marathonChatRequest.mockResolvedValue({
      answer: '참가비 무료 대회를 찾았어요.',
      appliedCriteria: { region: null, courseType: null, priceFrom: null, priceTo: 0 },
      recommendations: [
        {
          marathonId: 30,
          name: '2026 인천 마라톤',
          region: '인천',
          startDate: '2026-11-22',
          courseId: 301,
          courseName: '5KM',
          courseType: '5K',
          price: 0,
        },
      ],
    })

    const wrapper = mountView()
    await wrapper.find('textarea').setValue('참가비 0원 마라톤 추천')
    await wrapper.find('form.rg-composer').trigger('submit')
    await flushPromises()

    expect(wrapper.find('.rg-results-head small').text()).toBe('참가비 무료')
    expect(wrapper.find('.rg-price').text()).toBe('무료')
  })

  it('handles criteria-asking response cleanly without fabricating cards', async () => {
    api.marathonChatRequest.mockResolvedValue({
      answer: '지역, 개최일, 코스, 참가비 중 하나를 알려주세요.',
      appliedCriteria: null,
      recommendations: [],
    })

    const wrapper = mountView()
    await wrapper.find('textarea').setValue('마라톤 추천해줘')
    await wrapper.find('form.rg-composer').trigger('submit')
    await flushPromises()

    expect(wrapper.get('#results-title').text()).toBe('대화 이어가기')
    expect(wrapper.find('.rg-status-pill').text()).toBe('대화 중')
    expect(wrapper.findAll('.rg-card-list .rg-guide-card')).toHaveLength(0)
    expect(wrapper.find('.rg-criteria-box').exists()).toBe(true)
  })

  it('prevents duplicate submissions while pending and preserves input with retry on error', async () => {
    let rejectRequest
    api.marathonChatRequest
      .mockImplementationOnce(
        () =>
          new Promise((_, reject) => {
            rejectRequest = reject
          })
      )
      .mockResolvedValueOnce({
        answer: '재시도 성공 답변입니다.',
        appliedCriteria: { region: '부산' },
        recommendations: [],
      })

    const wrapper = mountView()
    await wrapper.find('textarea').setValue('부산 마라톤')
    await wrapper.find('form.rg-composer').trigger('submit')

    // Pending state blocks duplicate submission
    expect(wrapper.find('.rg-loading').exists()).toBe(true)
    await wrapper.find('form.rg-composer').trigger('submit')
    expect(api.marathonChatRequest).toHaveBeenCalledTimes(1)

    // Reject and verify input preservation + error alert
    rejectRequest(new Error('일시적인 오류가 발생했어요.'))
    await flushPromises()

    expect(wrapper.find('.rg-error').text()).toContain('일시적인 오류가 발생했어요.')
    expect(wrapper.find('textarea').element.value).toBe('부산 마라톤')

    // Retry button succeeds
    await wrapper.find('.rg-retry-btn').trigger('click')
    await flushPromises()

    expect(api.marathonChatRequest).toHaveBeenCalledTimes(2)
    expect(wrapper.find('.rg-error').exists()).toBe(false)
    expect(wrapper.text()).toContain('재시도 성공 답변입니다.')
  })

  it('saves bookmarks in sessionStorage, switches between pages, and restores on remount', async () => {
    api.marathonChatRequest
      .mockResolvedValueOnce({
        answer: '부산 추천 답변',
        conversationId: 'busan',
        appliedCriteria: { region: '부산' },
        recommendations: [
          { marathonId: 1, name: '부산 마라톤', region: '부산', startDate: '2026-10-25', courseId: 10, price: 50000 },
        ],
      })
      .mockResolvedValueOnce({
        answer: '제주 추천 답변',
        conversationId: 'jeju',
        appliedCriteria: { region: '제주' },
        recommendations: [
          { marathonId: 2, name: '제주 마라톤', region: '제주', startDate: '2026-11-01', courseId: 20, price: 40000 },
        ],
      })

    const wrapper = mountView()

    // First bookmark (Busan)
    await wrapper.find('textarea').setValue('부산 마라톤')
    await wrapper.find('form.rg-composer').trigger('submit')
    await flushPromises()

    expect(wrapper.findAll('.rg-entry')).toHaveLength(1)
    expect(wrapper.find('.rg-bookmark-title').text()).toBe('부산')

    expect(wrapper.text()).not.toContain('어떤 대회가 궁금하세요?')
    expect(wrapper.find('.rg-personal, .rg-examples').exists()).toBe(false)
    await wrapper.find('.rg-bookmark-new').trigger('click')
    expect(wrapper.text()).toContain('어떤 대회가 궁금하세요?')
    expect(wrapper.find('.rg-personal').exists()).toBe(true)
    expect(wrapper.find('.rg-examples').exists()).toBe(true)
    expect(wrapper.find('.rg-status-pill').text()).toBe('새 대화')

    await wrapper.find('textarea').setValue('제주 마라톤')
    await wrapper.find('form.rg-composer').trigger('submit')
    await flushPromises()

    const entries = wrapper.findAll('.rg-entry')
    expect(api.marathonChatRequest).toHaveBeenNthCalledWith(2, '제주 마라톤', undefined)
    expect(entries).toHaveLength(2)
    expect(entries[0].find('button').text()).toBe('제주')
    expect(entries[1].find('button').text()).toBe('부산')

    // Switch back to Busan bookmark
    await entries[1].find('button').trigger('click')
    await flushPromises()
    expect(wrapper.text()).toContain('부산 마라톤')
    expect(wrapper.text()).toContain('부산 추천 답변')

    // Simulate navigating to detail page and coming back (unmount + remount)
    wrapper.unmount()
    const remounted = mountView()
    await flushPromises()

    expect(remounted.findAll('.rg-entry')).toHaveLength(2)
    expect(remounted.text()).toContain('부산 마라톤')
    expect(remounted.text()).toContain('부산 추천 답변')

    api.marathonChatRequest.mockResolvedValueOnce({
      answer: '부산 후기', recommendations: [], conversationId: 'busan',
    })
    await remounted.get('textarea').setValue('첫 번째 후기 알려줘')
    await remounted.get('form.rg-composer').trigger('submit')
    await flushPromises()
    expect(api.marathonChatRequest).toHaveBeenLastCalledWith('첫 번째 후기 알려줘', 'busan')

    // Remove active bookmark
    await remounted.get('.rg-bookmark-new').trigger('click')
    expect(remounted.findAll('.rg-entry')).toHaveLength(2)
    expect(remounted.find('.rg-status-pill').text()).toBe('새 대화')
  })
})

it('uses the signed-in profile and identifies the actual source of a course rating', async () => {
  api.chatHistoryRequest.mockResolvedValue([])
  api.authState.member = { id: 42 }
  api.runningPreferencesRequest.mockResolvedValue({ courseType: '10K', scenery: true })
  api.marathonChatRequest.mockResolvedValue({
    conversationId: 'test-room',
    answer: '이전 대회의 풍경 평가를 확인했어요.',
    recommendations: [{
      marathonId: 535, name: '내년 대회', courseType: '10K', status: 'REGISTRATION_UPCOMING',
      match: { reasons: ['경관 평가 우선'], rating: {
        sourceId: 257, year: 2026, courseType: '10K', ratingCount: 3,
        beginner: 4, personalBest: 4.3, scenery: 4.7,
      } },
    }],
  })
  const wrapper = mountView()
  await flushPromises()
  await wrapper.get('.rg-personal button').trigger('click')
  await flushPromises()
  expect(api.marathonChatRequest).toHaveBeenCalledWith(expect.any(String), undefined, true)
  expect(wrapper.get('.rg-match a').attributes('href')).toBe('/marathons/257/reviews')
  expect(wrapper.get('.rg-match').text()).toContain('2026년 10K')
  expect(wrapper.text()).toContain('4.7')
  expect(wrapper.text()).toContain('접수 예정')
  wrapper.unmount()
  api.authState.member = null
})

it('opens saved history, starts a new chat without deletion and reopens it', async () => {
  api.authState.member = { id: 42 }
  api.runningPreferencesRequest.mockResolvedValue({})
  api.chatHistoryRequest.mockResolvedValueOnce(['서울', '경주', '제주', '부산'].map((title, i) => ({ id: 'r' + (i + 1), title, updatedAt: Date.now() })))
    .mockResolvedValue({
      turns: [{ question: '어디서 뛰지?', answer: '저장된 답변' }],
      response: { conversationId: 'r1', answer: '저장된 답변', recommendations: [] },
    })
  const wrapper = mountView()
  try {
    await flushPromises()
    expect(wrapper.text()).toContain('저장된 답변')
    await wrapper.get('.rg-bookmark-new').trigger('click')
    expect(wrapper.get('.rg-bookmark-title').text()).toBe('새 대화')
    expect(wrapper.get('summary').text()).toMatch(/^4\s/)
    const menu = wrapper.get('details').element
    menu.open = true
    document.body.click()
    expect(menu.open).toBe(false)
    await wrapper.get('summary').trigger('click')
    await wrapper.findAll('.rg-entry')[3].get('button').trigger('click')
    await flushPromises()
    expect(wrapper.get('.rg-bookmark-title').text()).toBe('부산')
    expect(wrapper.get('details').element.open).toBe(false)
    expect(api.chatHistoryRequest).toHaveBeenLastCalledWith('r4')
    await wrapper.get('summary').trigger('click')
    await wrapper.get('.rg-entry button').trigger('click')
    await flushPromises()
    expect(wrapper.text()).toContain('저장된 답변')
    expect(api.chatHistoryRequest).toHaveBeenLastCalledWith('r1')
    expect(wrapper.get('.rg-bookmark-title').text()).toBe('서울')
  } finally {
    wrapper.unmount()
    api.authState.member = null
  }
})
