import { reactive } from 'vue'

export const authState = reactive({
  member: null,
  csrf: null,
  loaded: false,
})

async function responseData(response) {
  const text = await response.text()
  let data = {}
  if (text) {
    try {
      data = JSON.parse(text)
    } catch {
      data = { message: text }
    }
  }
  if (!response.ok) {
    const error = new Error(data.message || data.detail || `요청에 실패했습니다. (${response.status})`)
    error.status = response.status
    throw error
  }
  return data
}

export async function refreshSession() {
  const response = await fetch('/api/members/session', {
    credentials: 'same-origin',
    cache: 'no-store',
  })
  const data = await responseData(response)
  if (data.member) {
    try {
      const saved = JSON.parse(sessionStorage.getItem('runchelin:ai-chat:v2') || 'null')
      const active = saved?.bookmarks?.find(item => item.id === saved.activeBookmarkId)
      if (active?.lastExchange?.conversationId) authState.resumeChat = active.lastExchange.conversationId
      sessionStorage.removeItem('runchelin:ai-chat:v2')
      sessionStorage.removeItem('runchelin:ai-chat:v1')
    } catch { /* Storage may be disabled. */ }
  }
  authState.member = data.member || null
  authState.csrf = data.csrf || null
  authState.loaded = true
  return data
}

export async function memberRequest(path, values = {}) {
  if (!authState.csrf) await refreshSession()
  const response = await fetch(`/api/members/${path}`, {
    method: 'POST',
    credentials: 'same-origin',
    headers: {
      'Content-Type': 'application/x-www-form-urlencoded;charset=UTF-8',
      'X-CSRF-Token': authState.csrf,
    },
    body: new URLSearchParams(values),
  })
  const data = await responseData(response)
  await refreshSession()
  return data
}

export async function marathonPicksRequest(filters, signal) {
  const params = new URLSearchParams(filters)
  const response = await fetch('/api/marathons/picks?' + params, { signal, cache: 'no-store' })
  return responseData(response)
}

export async function calendarRequest(id, remove = false) {
  if (id != null && !authState.csrf) await refreshSession()
  const path = '/api/members/me/bookmarks' + (id == null ? '' : '/' + encodeURIComponent(id))
  const response = await fetch(path, {
    method: id == null ? 'GET' : remove ? 'DELETE' : 'PUT',
    headers: id == null ? {} : { 'X-CSRF-Token': authState.csrf },
    cache: 'no-store',
  })
  return responseData(response)
}

export async function runningPreferencesRequest() {
  const response = await fetch('/api/members/preferences', {
    credentials: 'same-origin',
    cache: 'no-store',
  })
  return responseData(response)
}

export async function communityRequest(path, options = {}) {
  const method = (options.method || 'GET').toUpperCase()
  const headers = { ...(options.headers || {}) }
  const init = {
    ...options,
    method,
    credentials: 'same-origin',
    headers,
  }
  if (options.body !== undefined && typeof options.body !== 'string') {
    headers['Content-Type'] = 'application/json'
    init.body = JSON.stringify(options.body)
  }
  if (!['GET', 'HEAD', 'OPTIONS'].includes(method)) {
    if (!authState.csrf) await refreshSession()
    headers['X-CSRF-Token'] = authState.csrf
  }
  const response = await fetch(`/api/community/posts${path}`, init)
  return responseData(response)
}

export async function marathonOptionsRequest() {
  const response = await fetch('/api/marathons/options', {
    credentials: 'same-origin',
    cache: 'no-store',
  })
  return responseData(response)
}

export async function marathonDetailRequest(marathonId) {
  const response = await fetch(`/api/marathons/${encodeURIComponent(marathonId)}`, {
    credentials: 'same-origin',
    cache: 'no-store',
  })
  return responseData(response)
}

export async function marathonReviewsRequest(marathonId, page = 1) {
  const params = new URLSearchParams({ page: String(Math.max(1, Number(page) || 1)) })
  const response = await fetch(`/api/marathons/${encodeURIComponent(marathonId)}/reviews?${params.toString()}`, {
    credentials: 'same-origin',
    cache: 'no-store',
  })
  return responseData(response)
}

export async function marathonReviewSummaryRequest(id) {
  const response = await fetch(`/ai/marathons/${id}/reviews/summary`, {
    method: 'POST',
    credentials: 'same-origin',
  })
  const data = await responseData(response)
  if (data?.reviewCount === 0) return data
  if (!Number.isInteger(data?.reviewCount) || data.reviewCount < 1 ||
      typeof data.summary !== 'string' || !data.summary.trim() ||
      !Array.isArray(data.positivePoints) || !Array.isArray(data.negativePoints)) {
    throw new Error('리뷰 요약을 확인할 수 없습니다.')
  }
  return data
}

export async function marathonChatRequest(message, conversationId, personalized = false, comparisonIds) {
  const response = await fetch('/ai/marathons/chat', {
    method: 'POST',
    credentials: 'same-origin',
    headers: {
      ...(authState.member ? { 'X-CSRF-Token': authState.csrf } : {}),
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ message, conversationId: conversationId || undefined, personalized: personalized || undefined, comparisonIds }),
  })
  const data = await responseData(response)
  if (!data || typeof data.answer !== 'string' || !data.answer.trim()) {
    throw new Error('답변을 받지 못했어요. 잠시 후 다시 시도해 주세요.')
  }
  return {
    answer: data.answer.trim(),
    conversationId: data.conversationId,
    appliedCriteria: data.appliedCriteria || null,
    recommendations: Array.isArray(data.recommendations) ? data.recommendations : [],
    reviewCards: Array.isArray(data.reviewCards) ? data.reviewCards : [],
    reviewRecommendations: Array.isArray(data.reviewRecommendations) ? data.reviewRecommendations : null,
  }
}

export async function chatHistoryRequest(id, method = 'GET', title) {
  const path = '/api/members/chats' + (id ? '/' + encodeURIComponent(id) : '')
  return responseData(await fetch(path, {
    method, cache: 'no-store',
    headers: { 'X-CSRF-Token': authState.csrf },
    body: title ? new URLSearchParams({ title }) : undefined,
  }))
}
