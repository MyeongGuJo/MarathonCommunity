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
  const leap = view.get('[aria-label="2028-02-29 저장 2건"]')
  expect(leap.get('small').text()).toBe('2건')
  expect(leap.find('sup').exists()).toBe(false)
  await leap.trigger('click')
  expect(view.findAll('.entry')).toHaveLength(2)
  await view.get('[aria-label="B 저장 해제"]').trigger('click')
  expect(view.emitted('remove')).toEqual([[2]])
  await view.get('[aria-label="다음 달"]').trigger('click')
  expect(view.get('.entry strong').text()).toBe('C')
  view.unmount()
})

it('includes registration and explicit free cancellation dates across months, grouping one race per day', async () => {
  const races = [
    { marathonId: 1, name: '서울', eventDate: '2028-03-01', regStartDate: '2028-02-01',
      regEndDate: '2028-02-15', freeCancellationDate: '2028-02-15' },
    { marathonId: 2, name: '부산', eventDate: '2028-03-03', regEndDate: '2028-02-15' },
  ]
  const view = mount(RaceCalendar, {
    props: { races }, global: { stubs: { RouterLink: { template: '<a><slot /></a>' } } },
  })
  await view.get('[aria-label="이전 달"]').trigger('click')
  const row = view.get('.entry')
  await row.trigger('mouseenter')
  expect(view.findAll('.grid .related')).toHaveLength(1)
  expect(view.get('.grid .related').attributes('aria-label')).toContain('2028-02-01')
  expect(view.findAll('.entry.related')).toHaveLength(1)
  expect(row.classes()).toContain('related')
  await row.trigger('mouseleave')
  expect(view.find('.related').exists()).toBe(false)
  await view.findAll('.entry')[2].trigger('focusin')
  expect(view.findAll('.grid .related')).toHaveLength(1)
  expect(view.get('.grid .freeCancellationDate').classes()).toContain('muted')
  await view.findAll('.entry')[2].trigger('focusout')
  expect(view.find('.related').exists()).toBe(false)
  expect(view.get('[aria-label="2028-02-01 저장 1건"]').attributes('title')).toBe('접수 시작')
  await view.get('[aria-label="2028-02-15 저장 2건"]').trigger('click')
  expect(view.findAll('.entry')).toHaveLength(2)
  expect(view.findAll('.entry .freeCancellationDate')).toHaveLength(1)
  expect(view.findAll('.entry .regEndDate')).toHaveLength(2)
  view.unmount()
})
