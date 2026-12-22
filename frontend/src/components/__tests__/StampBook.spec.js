import { expect, it, vi } from 'vitest'
import { mount } from '@vue/test-utils'
import StampBook from '../StampBook.vue'

function book(count) {
  const records = Array.from({ length: count }, (_, i) => ({ marathonId: i+1, marathonName: '대회 '+(i+1) }))
  return mount(StampBook, {
    props: { records },
    global: { stubs: { RouterLink: { template: '<a><slot /></a>' } } },
  })
}

it.each([0, 4, 5, 8, 10, 12, 17])('fills four stamps per side in order for %i records', async count => {
  vi.useFakeTimers()
  const view = book(count)
  try {
    const seen = []
    for (let i = 0; i < Math.max(1,count); i += 8) {
      if (i) {
        await view.get('[aria-label="다음 페이지"]').trigger('click')
        await vi.advanceTimersByTimeAsync(700)
      }
      expect(view.get('.book-half-left .heading').text()).toContain('완주 ' + count + '회')
      for (const side of view.findAll('.book-half')) {
        const entries = side.findAll('.stamp b')
        expect(entries.length).toBe(Math.min(4, count-seen.length))
        seen.push(...entries.map(el => el.text()))
      }
    }
    expect(seen).toEqual(view.props('records').map(r => r.marathonName))
  } finally {
    view.unmount()
    vi.useRealTimers()
  }
})

it('keeps the shape of an existing stamp when a new record is added', async () => {
  const view = book(7)
  const shape = el => el.get('path').attributes('d')
  const styles = view.findAll('.stamp').map(el => el.attributes('style'))
  const before = view.findAll('.stamp').map(shape)
  expect(new Set(before).size).toBeGreaterThan(1)
  await view.setProps({ records: [{ marathonId: 9 }, ...view.props('records')] })
  expect(view.findAll('.stamp').slice(1).map(shape)).toEqual(before)
  expect(view.findAll('.stamp').slice(1).map(el => el.attributes('style'))).toEqual(styles)
  view.unmount()
})
