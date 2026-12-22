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

export function raceStatus(race, today) {
  const start = race.startDate || race.eventDate
  const end = race.endDate || start
  const { regStartDate: from, regEndDate: until } = race
  const status = (key, label, registration = label) => ({ key, label, registration })
  if (race.cancelled) return status('cancelled', '대회 취소', '접수 중단')
  if (end && end < today) return status('ended', '대회 종료', '접수 마감')
  if (start && start <= today) return status('race', end === start ? '대회 당일' : '대회 진행 중', '접수 마감')
  if (race.soldOut) return status('closed', '조기 마감', '정원 마감')
  if (until && until < today) return status('closed', '접수 마감')
  if (from && from > today) return status('upcoming', '접수 예정')
  if (!from) return status('unknown', '접수 일정 미정', '접수 시작일 미정')
  if (until === today) return status('urgent', '오늘 마감', '오늘까지 접수')
  if (until && Date.parse(until) - Date.parse(today) <= 3 * 86400000) {
    return status('urgent', '마감 임박', '접수 중')
  }
  return status('open', '접수 중')
}

export function accepting(key) {
  return key === 'open' || key === 'urgent'
}
