import { flushPromises, mount } from '@vue/test-utils'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import CommunityListView from '../CommunityListView.vue'
import { communityRequest } from '../../services/api'

let mockRoute = { path: '/community', query: {} }
const mockRouter = { replace: vi.fn() }

vi.mock('vue-router', () => ({
  RouterLink: {
    props: ['to'],
    template: '<a :href="typeof to === \'string\' ? to : \'\'"><slot /></a>',
  },
  useRoute: () => mockRoute,
  useRouter: () => mockRouter,
}))

vi.mock('../../services/api', () => ({
  communityRequest: vi.fn(),
}))

let wrapper

beforeEach(() => {
  communityRequest.mockReset()
  mockRouter.replace.mockReset()
})

afterEach(() => {
  wrapper?.unmount()
})

describe('CommunityListView', () => {
  it('여행기 목록에서 각 게시글과 대표 게시글의 댓글 수를 노출한다', async () => {
    mockRoute = { path: '/community', query: {} }
    communityRequest.mockResolvedValueOnce({
      posts: [
        {
          postId: 10,
          title: '제주 해안 러닝 후기',
          content: '바다 바람이 시원했습니다.',
          authorName: '러너A',
          region: '제주',
          createdAt: '2026-04-01T10:00:00',
          commentCount: 5,
          marathonSummary: { name: '제주 마라톤' },
        },
        {
          postId: 11,
          title: '서울 한강 새벽런',
          content: '상쾌한 아침이었습니다.',
          authorName: '러너B',
          region: '서울',
          createdAt: '2026-04-02T10:00:00',
          commentCount: 0,
        },
      ],
      page: 1,
      totalCount: 2,
      totalPages: 1,
    })

    wrapper = mount(CommunityListView, {
      global: { stubs: { CoastIllustration: true } },
    })
    await flushPromises()

    expect(wrapper.get('.lead .label').text()).toContain('댓글 5')
    const counts = wrapper.findAll('#list .comment-count')
    expect(counts).toHaveLength(2)
    expect(counts[0].text()).toBe('[5]')
    expect(counts[0].classes()).not.toContain('empty')
    expect(counts[1].text()).toBe('[0]')
    expect(counts[1].classes()).toContain('empty')
  })

  it('자유게시판 목록에서도 댓글 수를 노출한다', async () => {
    mockRoute = { path: '/community/free', query: {} }
    communityRequest.mockResolvedValueOnce({
      posts: [
        {
          postId: 20,
          title: '러닝화 추천 부탁드립니다',
          content: '입문자용 쿠션화 찾고 있어요.',
          authorName: '러너C',
          region: null,
          createdAt: '2026-04-03T10:00:00',
          commentCount: 12,
        },
      ],
      page: 1,
      totalCount: 1,
      totalPages: 1,
    })

    wrapper = mount(CommunityListView, {
      global: { stubs: { CoastIllustration: true } },
    })
    await flushPromises()

    expect(communityRequest).toHaveBeenCalledWith('?page=1&board=free')
    expect(wrapper.get('.lead .label').text()).toContain('댓글 12')
    expect(wrapper.get('#list .comment-count').text()).toBe('[12]')
  })
})
