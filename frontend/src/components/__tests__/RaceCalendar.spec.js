import { it, expect, vi } from 'vitest'
import { mount } from '@vue/test-utils'
import RaceCalendar from '../RaceCalendar.vue'

vi.mock('vue-router', () => ({ useRoute: () => ({ query: { race: '1' } }) }))

it('opens the selected race month, groups leap-day races and removes only the chosen one', async () => {
  const races = ['A','B','C'].map((name,i) => ({
    name, marathonId: i+1, eventDate: i === 2 ? '2028-03-01' : '2028-02-29',
  }))
  const view = mount(RaceCalendar, {
    props: { races }, global: { stubs: { RouterLink: { template: '<a><slot /></a>' } } },
  })
  await view.get('[aria-label="2028-02-29 저장 2건"]').trigger('click')
  expect(view.findAll('.entry')).toHaveLength(2)
  await view.get('[aria-label="B 캘박 해제"]').trigger('click')
  expect(view.emitted('remove')).toEqual([[2]])
  await view.get('[aria-label="다음 달"]').trigger('click')
  expect(view.get('.entry strong').text()).toBe('C')
  view.unmount()
})
