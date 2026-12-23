import { afterEach, describe, expect, it, vi } from 'vitest'
import { marathonChatRequest } from '../api'

describe('marathonChatRequest', () => {
  afterEach(() => {
    vi.restoreAllMocks()
  })

  it('sends POST /ai/marathons/chat and normalizes structured response', async () => {
    const fetchMock = vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      status: 200,
      text: async () =>
        JSON.stringify({
          answer: '  부산 하프 대회를 찾았어요.  ',
          appliedCriteria: { region: '부산', courseType: 'HALF', priceTo: 50000 },
          recommendations: [
            { marathonId: 12, name: '부산 바다 마라톤', courseType: 'HALF', price: 45000 },
          ],
        }),
    })

    const result = await marathonChatRequest('부산 5만 원 이하 하프')

    expect(fetchMock).toHaveBeenCalledWith('/ai/marathons/chat', {
      method: 'POST',
      credentials: 'same-origin',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ message: '부산 5만 원 이하 하프' }),
    })
    expect(result).toEqual({
      reviewCards: [],
      reviewRecommendations: null,
      answer: '부산 하프 대회를 찾았어요.',
      appliedCriteria: { region: '부산', courseType: 'HALF', priceTo: 50000 },
      recommendations: [
        { marathonId: 12, name: '부산 바다 마라톤', courseType: 'HALF', price: 45000 },
      ],
    })
  })

  it('requests personalized results without sending a client-selected member or scores', async () => {
    const fetchMock = vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      text: async () => JSON.stringify({ answer: '맞춤 추천' }),
    })
    await marathonChatRequest('추천', 'book-1', true)
    expect(JSON.parse(fetchMock.mock.calls[0][1].body)).toEqual({
      message: '추천', conversationId: 'book-1', personalized: true,
    })
  })

  it('falls back appliedCriteria to null and recommendations to empty array', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      status: 200,
      text: async () => JSON.stringify({ answer: '조건 하나를 알려주세요.' }),
    })

    const result = await marathonChatRequest('마라톤 추천해줘')

    expect(result).toEqual({
      reviewCards: [],
      reviewRecommendations: null,
      answer: '조건 하나를 알려주세요.',
      appliedCriteria: null,
      recommendations: [],
    })
  })

  it('sends only the current question and its conversation ID for follow-ups', async () => {
    const fetchMock = vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true, text: async () => JSON.stringify({ answer: '후기', conversationId: 'page-a' }),
    })
    const result = await marathonChatRequest('첫 번째 후기', 'page-a')
    expect(JSON.parse(fetchMock.mock.calls[0][1].body)).toEqual({ message: '첫 번째 후기', conversationId: 'page-a' })
    expect(result.conversationId).toBe('page-a')
  })

  it('throws when response answer is blank', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      status: 200,
      text: async () => JSON.stringify({ answer: '   ' }),
    })

    await expect(marathonChatRequest('부산 마라톤')).rejects.toThrow(
      '답변을 받지 못했어요. 잠시 후 다시 시도해 주세요.'
    )
  })

  it('throws server message on HTTP error status', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: false,
      status: 400,
      text: async () => JSON.stringify({ message: '질문을 1~500자로 입력해 주세요.' }),
    })

    await expect(marathonChatRequest('   ')).rejects.toThrow('질문을 1~500자로 입력해 주세요.')
  })
})
