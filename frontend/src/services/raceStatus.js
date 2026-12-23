import { onBeforeUnmount, ref } from 'vue'

const seoul = new Intl.DateTimeFormat('sv-SE', { timeZone: 'Asia/Seoul' })

export function useTodayKst() {
  const today = ref(seoul.format(new Date()))
  let timer
  function refresh() {
    today.value = seoul.format(new Date())
    const midnight = Date.parse(today.value + 'T00:00:00+09:00') + 86400000
    timer = setTimeout(refresh, midnight - Date.now() + 1)
  }
  refresh()
  onBeforeUnmount(() => clearTimeout(timer))
  return today
}

const display = (key, label, registration = label) => ({ key, label, registration })

const statuses = {
  REGISTRATION_UNKNOWN: display('unknown', '접수 일정 미정', '접수 시작일 미정'),
  REGISTRATION_UPCOMING: display('upcoming', '접수 예정'),
  REGISTRATION_OPEN: display('open', '접수 중'),
  REGISTRATION_CLOSING_SOON: display('urgent', '마감 임박', '접수 중'),
  REGISTRATION_LAST_DAY: display('urgent', '오늘 마감', '오늘까지 접수'),
  REGISTRATION_CLOSED: display('closed', '접수 마감'),
  SOLD_OUT: display('closed', '조기 마감', '정원 마감'),
  RACE_DAY: display('race', '대회 당일', '접수 마감'),
  IN_PROGRESS: display('race', '대회 진행 중', '접수 마감'),
  FINISHED: display('ended', '대회 종료', '접수 마감'),
  CANCELLED: display('cancelled', '대회 취소', '접수 중단'),
  POSTPONED: display('postponed', '대회 연기', '접수 일정 재확인'),
}

export function statusDisplay(status) {
  return statuses[status] ?? statuses.REGISTRATION_UNKNOWN
}

export function isUpcoming(race, today) {
  return race.eventDate >= today && !['CANCELLED', 'POSTPONED', 'FINISHED'].includes(race.status)
}

export function accepting(key) {
  return key === 'open' || key === 'urgent'
}
