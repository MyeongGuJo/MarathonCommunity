import { expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import { provide } from 'vue'
import QuickCalendar from '../QuickCalendar.vue'
import { useCalendar } from '../../services/calendar'
import { authState, calendarRequest } from '../../services/api'

vi.mock('../../services/api', async () => ({
  authState: (await import('vue')).reactive({ member: { id: 1 } }),
  calendarRequest: vi.fn(),
}))

it('shares a single list across cards, toggles the selected race and clears it on logout', async () => {
  calendarRequest.mockResolvedValueOnce([]).mockResolvedValueOnce([4]).mockResolvedValueOnce([])
  const view = mount({
    components: { QuickCalendar },
    setup() { provide('quickCalendar', useCalendar()) },
    template: '<QuickCalendar :id="4" /><QuickCalendar :id="9" />',
  })
  await flushPromises()
  expect(calendarRequest).toHaveBeenCalledTimes(1)
  await view.get('button').trigger('click')
  await flushPromises()
  expect(calendarRequest).toHaveBeenLastCalledWith(4, false)
  expect(view.findAll('[aria-pressed=true]')).toHaveLength(1)
  await view.get('button').trigger('click')
  await flushPromises()
  expect(calendarRequest).toHaveBeenLastCalledWith(4, true)
  authState.member = null
  await flushPromises()
  expect(view.find('button').exists()).toBe(false)
  view.unmount()
})
