import { it, expect } from 'vitest'
import { mount, flushPromises } from '@vue/test-utils'
import router, { passportLoginTarget } from '../../router'
import { authState } from '../../services/api'
import PassportLoginDialog from '../PassportLoginDialog.vue'

it('prompts guests before opening the passport and retains the requested tab after login', async () => {
  authState.loaded = true
  authState.member = null
  await router.push('/passport')
  expect(router.currentRoute.value.path).toBe('/')
  expect(passportLoginTarget.value).toBe('/passport')
  passportLoginTarget.value = ''
  await router.push('/picks')
  const destination = '/passport/manage?race=7'
  await router.push(destination)
  expect(router.currentRoute.value.path).toBe('/picks')
  expect(passportLoginTarget.value).toBe(destination)

  const open = () => mount(PassportLoginDialog, {
    attachTo: document.body, props: { destination: passportLoginTarget.value },
    global: { plugins: [router] },
  })
  const cancel = open()
  expect(cancel.get('dialog').element.open).toBe(true)
  await cancel.get('button').trigger('click')
  expect(cancel.emitted('dismiss')).toBeTruthy()
  expect(router.currentRoute.value.path).toBe('/picks')
  cancel.unmount()

  const login = open()
  await login.get('.primary').trigger('click')
  await flushPromises()
  expect(router.currentRoute.value.path).toBe('/account')
  expect(router.currentRoute.value.query.redirect).toBe(destination)
  login.unmount()
  passportLoginTarget.value = ''
  await router.push('/passport/runners/3')
  expect(router.currentRoute.value.name).toBe('runner-stamps')
  expect(passportLoginTarget.value).toBe('')
  authState.member = { id: 1 }
  await router.push(destination)
  expect(router.currentRoute.value.fullPath).toBe(destination)
  expect(passportLoginTarget.value).toBe('')
})
