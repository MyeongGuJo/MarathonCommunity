import { it, expect, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import PassportStamps from '../PassportStamps.vue'
import { fetchMyVerifications } from '../../services/verificationApi'

const route = vi.hoisted(() => ({ path: '/passport', query: {} }))
vi.mock('vue-router', () => ({ useRoute: () => route, useRouter: () => ({}) }))
vi.mock('../../services/api', () => ({ authState: { member: { id: 1 } } }))
vi.mock('../../services/verificationApi', () => ({ fetchMyVerifications: vi.fn() }))

it('shows existing certifications and offers only finished unverified races, saved first', async () => {
  fetchMyVerifications.mockResolvedValue([{ marathonId: 2, marathonName: '서울', finishTime: '01:30:00' }])
  const races = ['부산','서울','경주','제주'].map((name,i) => ({
    name, marathonId: i+1, status: i === 3 ? 'REGISTRATION_OPEN' : 'FINISHED',
  }))
  const options = { props: { races, ids: [3] }, global: { stubs: {
    RouterLink: { template: '<a><slot /></a>' }, MarathonVerificationBox: true,
  } } }
  const book = mount(PassportStamps, options)
  await flushPromises()
  expect(book.get('.stamp').text()).toContain('01:30:00')
  book.unmount()
  route.path = '/passport/manage'
  route.query.race = '3'
  const manage = mount(PassportStamps, options)
  await flushPromises()
  const choices = manage.findAll('button.entry')
  expect(choices.map(el => el.text().slice(0,2))).toEqual(['경주','부산'])
  expect(choices[0].attributes('aria-pressed')).toBe('true')
  manage.unmount()
})
