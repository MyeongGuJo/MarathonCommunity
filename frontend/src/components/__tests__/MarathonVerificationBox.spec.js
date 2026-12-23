import { beforeEach, describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import { reactive } from 'vue'
import MarathonVerificationBox from '../MarathonVerificationBox.vue'
import {
  fetchMyMarathonVerification,
  uploadMarathonCertificate,
} from '../../services/verificationApi'

const route = vi.hoisted(() => ({ fullPath: '/marathons/257' }))
vi.mock('vue-router', () => ({
  RouterLink: { template: '<a><slot /></a>' },
  useRoute: () => route,
}))

const mockAuthState = reactive({ member: { id: 1, nickname: '러너' } })
vi.mock('../../services/api', () => ({
  get authState() {
    return mockAuthState
  },
}))

vi.mock('../../services/verificationApi', () => ({
  fetchMyMarathonVerification: vi.fn(),
  uploadMarathonCertificate: vi.fn(),
}))

function createDeferred() {
  let resolve
  let reject
  const promise = new Promise((res, rej) => {
    resolve = res
    reject = rej
  })
  return { promise, resolve, reject }
}

function mountBox(props = { marathonId: 257, marathonName: '서울마라톤' }) {
  return mount(MarathonVerificationBox, {
    props,
    global: {
      stubs: {
        RouterLink: { template: '<a><slot /></a>' },
      },
    },
  })
}

async function selectFile(wrapper, file = new File(['img'], 'cert.png', { type: 'image/png' })) {
  const input = wrapper.get('input[type="file"]')
  Object.defineProperty(input.element, 'files', {
    value: [file],
    configurable: true,
  })
  await input.trigger('change')
}

describe('MarathonVerificationBox', () => {
  beforeEach(() => {
    vi.clearAllMocks()
    mockAuthState.member = { id: 1, nickname: '러너' }
  })

  it('ignores stale verified status when switching marathons quickly', async () => {
    const first = createDeferred()
    const second = createDeferred()
    fetchMyMarathonVerification
      .mockReturnValueOnce(first.promise)
      .mockReturnValueOnce(second.promise)

    const wrapper = mountBox({ marathonId: 257, marathonName: '서울마라톤' })
    await wrapper.setProps({ marathonId: 364, marathonName: '경주마라톤' })

    second.resolve({ verified: false, verification: null })
    await flushPromises()
    expect(wrapper.find('input[type="file"]').exists()).toBe(true)
    expect(wrapper.text()).not.toContain('참여 인증이 완료된 대회입니다')

    first.resolve({
      verified: true,
      verification: { marathonId: 257, verifiedAt: '2026-10-01T00:00:00' },
    })
    await flushPromises()

    expect(wrapper.find('input[type="file"]').exists()).toBe(true)
    expect(wrapper.text()).not.toContain('참여 인증이 완료된 대회입니다')
    wrapper.unmount()
  })

  it('ignores stale status error and preserves loading state for the latest marathon', async () => {
    const first = createDeferred()
    const second = createDeferred()
    fetchMyMarathonVerification
      .mockReturnValueOnce(first.promise)
      .mockReturnValueOnce(second.promise)

    const wrapper = mountBox({ marathonId: 257 })
    await wrapper.setProps({ marathonId: 364 })

    first.reject(new Error('이전 대회 조회 실패'))
    await flushPromises()
    expect(wrapper.text()).toContain('인증 상태를 확인하고 있습니다.')
    expect(wrapper.find('.form-error').exists()).toBe(false)

    second.resolve({ verified: false, verification: null })
    await flushPromises()
    expect(wrapper.find('input[type="file"]').exists()).toBe(true)
    expect(wrapper.find('.form-error').exists()).toBe(false)
    wrapper.unmount()
  })

  it('ignores stale status error arriving after the latest marathon finished loading', async () => {
    const first = createDeferred()
    const second = createDeferred()
    fetchMyMarathonVerification
      .mockReturnValueOnce(first.promise)
      .mockReturnValueOnce(second.promise)

    const wrapper = mountBox({ marathonId: 257 })
    await wrapper.setProps({ marathonId: 364 })

    second.resolve({ verified: false, verification: null })
    await flushPromises()
    expect(wrapper.find('input[type="file"]').exists()).toBe(true)

    first.reject(new Error('이전 대회 조회 실패'))
    await flushPromises()
    expect(wrapper.find('input[type="file"]').exists()).toBe(true)
    expect(wrapper.find('.form-error').exists()).toBe(false)
    wrapper.unmount()
  })

  it('ignores stale upload success when marathon changes mid-upload', async () => {
    const upload = createDeferred()
    fetchMyMarathonVerification
      .mockResolvedValueOnce({ verified: false, verification: null })
      .mockResolvedValueOnce({ verified: false, verification: null })
    uploadMarathonCertificate.mockReturnValueOnce(upload.promise)

    const wrapper = mountBox({ marathonId: 257 })
    await flushPromises()
    await selectFile(wrapper)
    await wrapper.get('button').trigger('click')

    await wrapper.setProps({ marathonId: 364 })
    await flushPromises()
    expect(wrapper.find('input[type="file"]').exists()).toBe(true)

    upload.resolve({
      verification: { marathonId: 257, verifiedAt: '2026-10-01T00:00:00' },
      message: '마라톤 참여 인증이 완료되었습니다.',
    })
    await flushPromises()

    expect(wrapper.find('input[type="file"]').exists()).toBe(true)
    expect(wrapper.text()).not.toContain('참여 인증이 완료된 대회입니다')
    expect(wrapper.emitted('verified')).toBeUndefined()
    wrapper.unmount()
  })

  it('ignores stale upload failure when marathon changes mid-upload', async () => {
    const upload = createDeferred()
    fetchMyMarathonVerification
      .mockResolvedValueOnce({ verified: false, verification: null })
      .mockResolvedValueOnce({ verified: false, verification: null })
    uploadMarathonCertificate.mockReturnValueOnce(upload.promise)

    const wrapper = mountBox({ marathonId: 257 })
    await flushPromises()
    await selectFile(wrapper)
    await wrapper.get('button').trigger('click')

    await wrapper.setProps({ marathonId: 364 })
    await flushPromises()

    upload.reject(new Error('이전 대회 업로드 실패'))
    await flushPromises()

    expect(wrapper.find('input[type="file"]').exists()).toBe(true)
    expect(wrapper.find('.form-error').exists()).toBe(false)
    wrapper.unmount()
  })

  it('completes verification normally when staying on the same marathon', async () => {
    fetchMyMarathonVerification.mockResolvedValueOnce({ verified: false, verification: null })
    const verification = { marathonId: 257, verifiedAt: '2026-10-01T00:00:00' }
    uploadMarathonCertificate.mockResolvedValueOnce({
      verification,
      message: '마라톤 참여 인증이 완료되었습니다.',
    })

    const wrapper = mountBox({ marathonId: 257 })
    await flushPromises()
    await selectFile(wrapper)
    await wrapper.get('button').trigger('click')
    await flushPromises()

    expect(wrapper.text()).toContain('참여 인증이 완료된 대회입니다')
    expect(wrapper.emitted('verified')).toEqual([[verification]])
    wrapper.unmount()
  })
})
