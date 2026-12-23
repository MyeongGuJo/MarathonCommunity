import { expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import PostFormView from '../PostFormView.vue'
import { communityRequest } from '../../services/api'

const query = vi.hoisted(() => ({ marathonId: '5' }))
vi.mock('vue-router', () => ({
  useRoute: () => ({ params: {}, query, path: '/community/write' }),
  useRouter: () => ({ replace: vi.fn() }),
  RouterLink: { template: '<a><slot /></a>' },
}))
vi.mock('../../services/verificationApi', () => ({
  fetchMyMarathonVerification: async () => ({ verified: false }),
}))

vi.mock('../../services/api', () => ({
  authState: { member: null },
  marathonOptionsRequest: async () => [{ marathonId: 5, name: '대회', status: 'FINISHED' }, { marathonId: 6, name: '미래', status: 'REGISTRATION_OPEN' }],
  communityRequest: vi.fn(async () => ({ postId: 11 })),
}))

it('sends optional scores for a race and clears them when switching to the free board', async () => {
  const wrapper = mount(PostFormView)
  await flushPromises()
  expect(wrapper.get('#postMarathon').text()).not.toContain('미래')
  await wrapper.get('.rating-toggle input').setValue(true)
  await wrapper.get('.rating-box select').setValue('10K')
  for (const field of ['beginner', 'personalBest', 'scenery']) {
    await wrapper.get('input[name="' + field + '"][value="4"]').setValue()
  }
  await wrapper.get('form').trigger('submit')
  await flushPromises()
  expect(communityRequest.mock.calls[0][1].body.rating).toEqual({
    courseType: '10K', beginner: 4, personalBest: 4, scenery: 4, tip: null,
  })
  await wrapper.get('#postMarathon option').setSelected()
  await wrapper.get('form').trigger('submit')
  expect(wrapper.find('.rating-box').exists()).toBe(false)
  expect(communityRequest.mock.calls[1][1].body).toMatchObject({ rating: null, marathonId: null })
})

it('blocks an upcoming marathon supplied by URL', async () => {
  communityRequest.mockClear()
  query.marathonId = '6'
  const wrapper = mount(PostFormView)
  await flushPromises()
  expect(wrapper.get('button[type="submit"]').element.disabled).toBe(true)
  await wrapper.get('form').trigger('submit')
  expect(communityRequest).not.toHaveBeenCalled()
  wrapper.unmount()
  query.marathonId = '5'
})
