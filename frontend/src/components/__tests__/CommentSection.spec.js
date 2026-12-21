import { mount, flushPromises } from '@vue/test-utils'
import { beforeEach, afterEach, expect, it, vi } from 'vitest'
import CommentSection from '../CommentSection.vue'
import { authState, communityRequest } from '../../services/api'

vi.mock('../../services/api', () => ({
  authState: { member: null },
  communityRequest: vi.fn(),
}))

const root = { commentId: 3, content: '원문', authorName: '러너', replyCount: 1, canEdit: true, canDelete: true }
const page = item => ({ comments: [item], totalCount: 1, totalPages: 1, page: 1 })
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

it('답글 등록 실패 시 내용을 보존하고 성공 후 비운다', async () => {
  await render()
  communityRequest.mockResolvedValueOnce(page({ commentId: 4, content: '답글' }))
  await click('답글 1개 보기')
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
  expect(wrapper.get('.replies textarea').element.value).toBe('')
})

it('본인 댓글 수정과 삭제 후 목록을 갱신한다', async () => {
  await render()
  await click('수정')
  await wrapper.get('textarea').setValue('변경')
  communityRequest.mockResolvedValueOnce({}).mockResolvedValueOnce(page({ ...root, content: '변경' }))
  await wrapper.get('form').trigger('submit')
  await flushPromises()
  expect(communityRequest).toHaveBeenCalledWith('/1/comments/3', { method: 'PATCH', body: { content: '변경' } })
  expect(wrapper.text()).toContain('변경')
  vi.spyOn(window, 'confirm').mockReturnValue(true)
  communityRequest.mockResolvedValueOnce({}).mockResolvedValueOnce(page({ ...root, deleted: true }))
  await click('삭제')
  expect(communityRequest).toHaveBeenCalledWith('/1/comments/3', { method: 'DELETE', body: undefined })
  expect(wrapper.text()).toContain('삭제된 댓글입니다.')
})
