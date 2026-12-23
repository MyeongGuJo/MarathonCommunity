import { expect, it } from 'vitest'
import { isUpcoming, statusDisplay } from './raceStatus'

it.each([
  ['REGISTRATION_UNKNOWN', '접수 일정 미정'],
  ['REGISTRATION_UPCOMING', '접수 예정'],
  ['REGISTRATION_OPEN', '접수 중'],
  ['REGISTRATION_CLOSING_SOON', '마감 임박'],
  ['REGISTRATION_LAST_DAY', '오늘 마감'],
  ['REGISTRATION_CLOSED', '접수 마감'],
  ['SOLD_OUT', '조기 마감'],
  ['RACE_DAY', '대회 당일'],
  ['IN_PROGRESS', '대회 진행 중'],
  ['FINISHED', '대회 종료'],
  ['CANCELLED', '대회 취소'],
  ['POSTPONED', '대회 연기'],
])('displays %s as %s', (status, label) => {
  expect(statusDisplay(status).label).toBe(label)
})

it.each(['CANCELLED', 'POSTPONED'])('excludes %s from upcoming races', (status) => {
  expect(isUpcoming({ status, eventDate: '2027-04-03' }, '2027-01-01')).toBe(false)
})
