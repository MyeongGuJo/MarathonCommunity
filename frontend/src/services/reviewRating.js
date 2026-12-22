export const ratingFields = [
  { key: 'beginner', label: '입문자 만족도' },
  { key: 'personalBest', label: '기록 도전 만족도' },
  { key: 'scenery', label: '경관 만족도' },
]

export const courseNames = { FULL: '풀', HALF: '하프', '10K': '10K', '5K': '5K', ETC: '기타' }

export function reviewTarget(race) {
  if (race?.status === 'FINISHED') return race
  return race?.previousFinishedEdition ?? null
}

export function reviewWriteRoute(target) {
  return { path: '/community/write', query: { marathonId: String(target.marathonId), requireMarathon: 'true' } }
}
