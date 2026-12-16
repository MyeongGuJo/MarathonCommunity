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
