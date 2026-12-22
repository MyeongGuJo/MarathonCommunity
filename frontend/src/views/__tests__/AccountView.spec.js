import { beforeEach, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import PassportPreferences from '../../components/PassportPreferences.vue'
import AccountView from '../AccountView.vue'
import { authState, memberRequest, runningPreferencesRequest } from '../../services/api'

const { route, replace } = vi.hoisted(() => ({ route: { path: '/signup', query: {} }, replace: vi.fn() }))
vi.mock('vue-router', () => ({
  useRoute: () => route,
  useRouter: () => ({ replace }),
  RouterLink: { template: '<a><slot /></a>' },
}))
vi.mock('../../services/api', () => ({
  authState: { member: null },
  memberRequest: vi.fn(),
  runningPreferencesRequest: vi.fn(),
}))

beforeEach(() => {
  vi.resetAllMocks()
  route.path = '/signup'
  route.query = {}
  authState.member = null
})

async function startSignup() {
  const wrapper = mount(AccountView)
  await wrapper.get('input[type=text]').setValue('모모')
  await wrapper.get('input[type=email]').setValue('momo@example.org')
  await wrapper.get('input[type=password]').setValue('example123')
  await wrapper.get('form').trigger('submit')
  expect(memberRequest).not.toHaveBeenCalled()
  return wrapper
}

it('submits the account and optional preferences together and restores the intended page', async () => {
  route.query = { redirect: '/community/write' }
  const wrapper = await startSignup()
  await wrapper.get('.goals button').trigger('click')
  await wrapper.findAll('select')[0].setValue('NEW')
  await wrapper.findAll('select')[1].setValue('제주')
  await wrapper.findAll('.choices')[0].findAll('button')[2].trigger('click')
  const ratings = wrapper.findAll('.choices')[1].findAll('button')
  await Promise.all([ratings[0].trigger('click'), ratings[2].trigger('click')])
  await wrapper.get('.switcher button').trigger('click')
  expect(wrapper.get('input[type=text]').element.value).toBe('모모')
  await wrapper.get('form').trigger('submit')
  expect(wrapper.findAll('[aria-pressed=true]')).toHaveLength(4)
  await wrapper.get('form').trigger('submit')
  await flushPromises()
  expect(memberRequest).toHaveBeenCalledWith('signup', {
    name: '모모', email: 'momo@example.org', password: 'example123',
    goal: 'FINISH', experience: 'NEW', preferredRegion: '제주', courseType: '10K',
    beginner: true, scenery: true,
  })
  expect(replace).toHaveBeenCalledWith('/community/write')
})

it('allows skipping even after making a choice', async () => {
  const wrapper = await startSignup()
  await wrapper.get('.goals button').trigger('click')
  await wrapper.findAll('.switcher button')[1].trigger('click')
  expect(memberRequest).toHaveBeenCalledWith('signup', {
    name: '모모', email: 'momo@example.org', password: 'example123',
  })
})

it('loads saved choices, supports clearing and does not send null strings', async () => {
  route.path = '/passport/preferences'
  authState.member = { id: 7, name: '모모' }
  runningPreferencesRequest.mockResolvedValue({ goal: 'TRAVEL', preferredRegion: null, scenery: true })
  const wrapper = mount(PassportPreferences)
  await flushPromises()
  expect(wrapper.findAll('[aria-pressed=true]')).toHaveLength(2)
  await wrapper.get('form').trigger('submit')
  await flushPromises()
  expect(memberRequest).toHaveBeenCalledWith('preferences', { goal: 'TRAVEL', scenery: true })
  await wrapper.get('.switcher button').trigger('click')
  await wrapper.get('form').trigger('submit')
  await flushPromises()
  expect(memberRequest).toHaveBeenLastCalledWith('preferences', {})
  expect(wrapper.get('[role=status]').text()).toContain('저장')
})

it('prevents accidental overwrite on load failure and retries', async () => {
  route.path = '/passport/preferences'
  authState.member = { id: 7, name: '모모' }
  runningPreferencesRequest.mockRejectedValueOnce(new Error('연결 오류')).mockResolvedValueOnce({})
  const wrapper = mount(PassportPreferences)
  await flushPromises()
  expect(wrapper.get('[role=alert]').text()).toBe('연결 오류')
  expect(wrapper.find('[type=submit]').exists()).toBe(false)
  await wrapper.get('button').trigger('click')
  await flushPromises()
  expect(wrapper.find('[type=submit]').exists()).toBe(true)
})

it('keeps login a single step', async () => {
  route.path = '/account'
  const wrapper = mount(AccountView)
  await wrapper.get('form').trigger('submit')
  expect(memberRequest).toHaveBeenCalledWith('login', { email: '', password: '' })
})
