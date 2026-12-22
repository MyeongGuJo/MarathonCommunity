import { expect, it } from 'vitest'
import { raceStatus } from './raceStatus'

const race = { startDate: '2027-04-03', regStartDate: '2027-01-01', regEndDate: '2027-01-15' }
it.each([
  ['2026-12-31', '접수 예정'],
  ['2027-01-01', '접수 중'],
  ['2027-01-11', '접수 중'],
  ['2027-01-12', '마감 임박'],
  ['2027-01-15', '오늘 마감'],
  ['2027-01-16', '접수 마감'],
  ['2027-04-03', '대회 당일'],
  ['2027-04-04', '대회 종료'],
])('%s shows %s', (today, label) => {
  expect(raceStatus(race, today).label).toBe(label)
})

it('respects overrides, incomplete dates and multi-day races', () => {
  const today = '2027-01-15'
  expect(raceStatus({ ...race, soldOut: true }, today).label).toBe('조기 마감')
  expect(raceStatus({ ...race, cancelled: true }, today).label).toBe('대회 취소')
  expect(raceStatus({ regEndDate: today }, today).key).toBe('unknown')
  expect(raceStatus({ ...race, endDate: '2027-04-04' }, '2027-04-04').label).toBe('대회 진행 중')
})
