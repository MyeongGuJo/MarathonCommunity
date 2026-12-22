import { mount, flushPromises } from '@vue/test-utils'
import { beforeEach, afterEach, expect, it, vi } from 'vitest'
import CommentSection from '../CommentSection.vue'
import globalCss from '../../style.css?inline'
import { authState, communityRequest } from '../../services/api'

vi.mock('../../services/api', () => ({
  authState: { member: null },
  communityRequest: vi.fn(),
}))

const root = { commentId: 3, content: '원문', authorName: '러너', replyCount: 1, canEdit: true, canDelete: true }
const page = item => ({ comments: [item], totalCount: 1, totalPages: 1, page: 1, size: 10 })
let wrapper
async function render(item = root) {
  communityRequest.mockResolvedValueOnce(page(item))
  wrapper = mount(CommentSection, {
    props: { postId: 1 },
    global: { stubs: { RouterLink: true } },
  })
  await flushPromises()
}
const click = async label => {
  await wrapper.findAll('button').find(b => b.text() === label).trigger('click')
  await flushPromises()
}

beforeEach(() => {
  communityRequest.mockReset()
  authState.member = { id: 4 }
})
afterEach(() => {
  wrapper?.unmount()
  vi.restoreAllMocks()
})

it('한글 조합이 끝나기 전에도 글자 수와 등록 버튼을 갱신한다', async () => {
  await render()
  const field = wrapper.get('form textarea')
  await field.trigger('compositionstart')
  for (const [text, count] of [['한', 1], ['한글', 2], ['', 0]]) {
    field.element.value = text
    await field.trigger('input')
    expect(wrapper.get('form small').text()).toBe(count + ' / 500')
    expect(wrapper.get('form button').element.disabled).toBe(count === 0)
  }
  await field.trigger('compositionend')
})

it('한글 조합 중 500번째 글자는 완성할 수 있고 다음 글자는 입력되지 않는다', async () => {
  await render()
  const form = wrapper.get('form')
  const field = form.get('textarea')
  const prefix = '가'.repeat(499)
  await field.trigger('compositionstart')
  await field.setValue(prefix + 'ㅎ')
  await field.setValue(prefix + '한')
  await field.setValue(prefix + '한ㄱ')
  await field.trigger('compositionend')
  expect(field.element.value).toBe(prefix + '한')
  expect(form.get('small').text()).toBe('500 / 500')
  expect(form.get('button').element.disabled).toBe(false)
  await field.setValue(prefix)
  await field.setValue(prefix + '글')
  expect(field.element.value).toBe(prefix + '글')
})

it('중간에 붙여넣으면 남은 글자 수만 입력하고 뒤의 문장을 보존한다', async () => {
  await render()
  const field = wrapper.get('form textarea')
  const prefix = '가'.repeat(498)
  await field.setValue(prefix + '끝')
  field.element.value = prefix + '😀추가끝'
  const caret = (prefix + '😀추가').length
  field.element.setSelectionRange(caret, caret)
  await field.trigger('input', { inputType: 'insertFromPaste' })
  expect(field.element.value).toBe(prefix + '😀끝')
  expect(wrapper.get('form small').text()).toBe('500 / 500')
})

it('긴 텍스트를 붙여넣으면 500자까지만 입력된다', async () => {
  await render()
  const field = wrapper.get('form textarea')
  await field.setValue('😀'.repeat(520))
  expect(field.element.value).toBe('😀'.repeat(500))
})

it('작성자와 시각, 답글 버튼을 같은 줄에 두고 펼친 답글에 화살표를 표시한다', async () => {
  await render({ ...root, createdAt: '2026-12-22T08:12:00' })
  const byline = wrapper.get('.byline')
  expect(byline.get('strong').text()).toBe(root.authorName)
  expect(byline.get('time').text()).toBe('08:12')
  communityRequest.mockResolvedValueOnce(page({ commentId: 4, content: '답글' }))
  await click('답글 1개 보기')
  expect(byline.get('.toggle').text()).toBe('답글 1개 접기')
  expect(wrapper.get('.replies .turn').text()).toBe('↳')
})

it('공통 안내문 스타일이 댓글과 답글 본문에 적용되지 않는다', async () => {
  const style = document.createElement('style')
  style.textContent = globalCss
  document.head.append(style)
  try {
    await render()
    document.body.append(wrapper.element)
    communityRequest.mockResolvedValueOnce(page({ commentId: 4, content: '답글' }))
    await click('답글 1개 보기')
    const contents = wrapper.findAll('.entry > .comment-content')
    expect(contents).toHaveLength(2)
    for (const content of contents) {
      const css = getComputedStyle(content.element)
      expect(parseFloat(css.borderLeftWidth) || 0).toBe(0)
      expect(parseFloat(css.paddingLeft) || 0).toBe(0)
      expect(parseFloat(css.marginTop) || 0).toBe(0)
      expect(css.background).not.toContain('var(--paper-soft)')
    }
  } finally {
    style.remove()
    wrapper.element.remove()
  }
})

it('비회원도 삭제된 부모의 답글을 펼쳐 읽을 수 있다', async () => {
  authState.member = null
  await render({ ...root, deleted: true })
  expect(wrapper.text()).not.toContain('원문')
  expect(communityRequest).toHaveBeenCalledTimes(1)
  communityRequest.mockResolvedValueOnce(page({ commentId: 4, content: '남은 답글' }))
  await click('답글 1개 보기')
  expect(communityRequest).toHaveBeenLastCalledWith('/1/comments?page=1&parentCommentId=3')
  expect(wrapper.text()).toContain('남은 답글')
  expect(wrapper.find('textarea').exists()).toBe(false)
})

it('댓글 번호 없이 제목에 전체 개수와 하단에 현재 페이지를 표시한다', async () => {
  communityRequest.mockResolvedValueOnce({ ...page(root), page: 2, totalPages: 2, totalCount: 11 })
  await render()
  expect(wrapper.get('h3').text()).toBe('댓글 11')
  expect(wrapper.get('.pager').text()).toContain('2 / 2')
  expect(wrapper.find('.ordinal').exists()).toBe(false)
})

it('첫 답글은 바로 작성할 수 있고 취소하면 입력창을 닫는다', async () => {
  await render({ ...root, replyCount: 0 })
  communityRequest.mockResolvedValueOnce({ comments: [], totalCount: 0, page: 1, totalPages: 0 })
  await click('답글')
  expect(wrapper.find('.replies textarea').exists()).toBe(true)
  await click('취소')
  expect(wrapper.find('.replies').exists()).toBe(false)
})

it('빈 답글에서 취소로 포커스가 옮겨져도 높이를 유지하고 한 번에 입력창만 닫는다', async () => {
  await render()
  communityRequest.mockResolvedValueOnce(page({ commentId: 4, content: '기존 답글' }))
  await click('답글 1개 보기')
  await click('답글 쓰기')
  const field = wrapper.get('.replies textarea')
  const cancel = wrapper.get('.replies button[type="button"]')
  await cancel.trigger('mousedown')
  await field.trigger('blur')
  expect(field.classes()).toContain('expanded')
  await cancel.trigger('mouseup')
  await cancel.trigger('click')
  expect(wrapper.find('.replies textarea').exists()).toBe(false)
  expect(wrapper.get('.replies').text()).toContain('기존 답글')
  expect(wrapper.get('.replies').text()).toContain('답글 쓰기')
})

it('답글을 읽을 때는 입력창을 숨기고 등록 실패 시 내용을 보존한다', async () => {
  await render()
  communityRequest.mockResolvedValueOnce(page({ commentId: 4, content: '답글' }))
  await click('답글 1개 보기')
  expect(wrapper.find('.replies form').exists()).toBe(false)
  await click('답글 쓰기')
  const form = wrapper.get('.replies form')
  await form.get('textarea').setValue(' 새 답글 ')
  communityRequest.mockRejectedValueOnce(new Error('등록 실패'))
  await form.trigger('submit')
  await flushPromises()
  expect(form.get('textarea').element.value).toContain('새 답글')
  expect(communityRequest).toHaveBeenLastCalledWith('/1/comments', {
    method: 'POST', body: { content: '새 답글', parentCommentId: 3 },
  })
  communityRequest.mockResolvedValueOnce({}).mockResolvedValueOnce(page({ commentId: 5, content: '새 답글' }))
  await form.trigger('submit')
  await flushPromises()
  expect(wrapper.find('.replies textarea').exists()).toBe(false)
  await click('답글 쓰기')
  expect(wrapper.get('.replies textarea').element.value).toBe('')
})

it('본인 댓글 수정과 삭제 후 목록을 갱신한다', async () => {
  await render()
  await wrapper.get('summary').trigger('click')
  await click('수정')
  await wrapper.get('.entry textarea').setValue('변경')
  communityRequest.mockResolvedValueOnce({}).mockResolvedValueOnce(page({ ...root, content: '변경' }))
  await wrapper.get('.entry form').trigger('submit')
  await flushPromises()
  expect(communityRequest).toHaveBeenCalledWith('/1/comments/3', { method: 'PATCH', body: { content: '변경' } })
  expect(wrapper.text()).toContain('변경')
  vi.spyOn(window, 'confirm').mockReturnValue(true)
  communityRequest.mockResolvedValueOnce({}).mockResolvedValueOnce(page({ ...root, deleted: true }))
  await click('삭제')
  expect(communityRequest).toHaveBeenCalledWith('/1/comments/3', { method: 'DELETE', body: undefined })
  expect(wrapper.text()).toContain('삭제된 댓글입니다.')
})

it('게시글 전체 활성 댓글 수(commentCount)를 제목에 표시하고 답글 변경 시 동기화한다', async () => {
  communityRequest.mockResolvedValueOnce({ ...page(root), totalCount: 1, commentCount: 2 })
  wrapper = mount(CommentSection, {
    props: { postId: 1 },
    global: { stubs: { RouterLink: true } },
  })
  await flushPromises()
  expect(wrapper.get('h3').text()).toBe('댓글 2')

  communityRequest.mockResolvedValueOnce({ ...page({ commentId: 4, content: '답글' }), totalCount: 1, commentCount: 2 })
  await click('답글 1개 보기')
  await click('답글 쓰기')
  const form = wrapper.get('.replies form')
  await form.get('textarea').setValue('새 답글')
  communityRequest
    .mockResolvedValueOnce({})
    .mockResolvedValueOnce({ ...page({ commentId: 5, content: '새 답글' }), totalCount: 2, commentCount: 3 })
  await form.trigger('submit')
  await flushPromises()

  expect(wrapper.get('h3').text()).toBe('댓글 3')
})

it('비회원에게는 입력창형 로그인 유도 영역을 노출한다', async () => {
  authState.member = null
  communityRequest.mockResolvedValueOnce({ ...page(root), totalCount: 1, commentCount: 1 })
  wrapper = mount(CommentSection, {
    props: { postId: 1 },
    global: {
      stubs: {
        RouterLink: {
          props: ['to'],
          template: '<a :href="to"><slot /></a>',
        },
      },
    },
  })
  await flushPromises()
  const prompt = wrapper.get('a.login-prompt')
  expect(prompt.attributes('href')).toBe('/account')
  expect(prompt.text()).toContain('로그인 후 댓글을 남겨 보세요.')
  expect(prompt.get('.login-prompt-btn').text()).toBe('로그인 ↗')
})
