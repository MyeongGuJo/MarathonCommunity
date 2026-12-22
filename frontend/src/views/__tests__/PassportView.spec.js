import { expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import PassportView from '../PassportView.vue'
import { fetchMemberVerifications, fetchMyVerifications } from '../../services/verificationApi'
import { calendarRequest, marathonOptionsRequest } from '../../services/api'

vi.mock('vue-router', () => ({ useRoute: () => ({ params: { memberId: '2' } }) }))
vi.mock('../../services/api', () => ({
  authState: { member: { id: 1 } }, calendarRequest: vi.fn(), marathonOptionsRequest: vi.fn(),
}))
vi.mock('../../services/verificationApi', () => ({
  fetchMemberVerifications: vi.fn(), fetchMyVerifications: vi.fn(),
}))

it('shows only the selected runner’s public stamps without requesting private data', async () => {
  fetchMemberVerifications.mockResolvedValue({
    memberId: 2, memberName: '한강', verifications: [{ marathonId: 3, marathonName: '서울 마라톤' }],
  })
  const view = mount(PassportView, {
    global: { stubs: { RouterLink: { template: '<a><slot /></a>' } } },
  })
  await flushPromises()
  expect(fetchMemberVerifications).toHaveBeenCalledWith('2')
  expect(view.get('h1').text()).toContain('한강')
  expect(view.get('.stamp').text()).toContain('서울 마라톤')
  expect(view.find('[aria-label="여권 목차"]').exists()).toBe(false)
  expect(calendarRequest).not.toHaveBeenCalled()
  expect(marathonOptionsRequest).not.toHaveBeenCalled()
  expect(fetchMyVerifications).not.toHaveBeenCalled()
  view.unmount()
})
