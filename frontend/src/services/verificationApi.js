import { authState, refreshSession } from './api'

async function parseResponse(response) {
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

export async function fetchMyMarathonVerification(marathonId) {
  const response = await fetch(`/api/marathons/${encodeURIComponent(marathonId)}/verifications/me`, {
    credentials: 'same-origin',
    cache: 'no-store',
  })
  return parseResponse(response)
}

export async function uploadMarathonCertificate(marathonId, file) {
  if (!authState.csrf) await refreshSession()
  const formData = new FormData()
  formData.append('file', file)

  const response = await fetch(`/api/marathons/${encodeURIComponent(marathonId)}/verifications`, {
    method: 'POST',
    credentials: 'same-origin',
    headers: {
      'X-CSRF-Token': authState.csrf,
    },
    body: formData,
  })
  return parseResponse(response)
}

export async function deleteMyMarathonVerification(marathonId) {
  if (!authState.csrf) await refreshSession()
  const response = await fetch(`/api/marathons/${encodeURIComponent(marathonId)}/verifications/me`, {
    method: 'DELETE',
    credentials: 'same-origin',
    headers: {
      'X-CSRF-Token': authState.csrf,
    },
  })
  return parseResponse(response)
}

export async function fetchMyVerifications() {
  const response = await fetch('/api/members/me/verifications', {
    credentials: 'same-origin',
    cache: 'no-store',
  })
  return parseResponse(response)
}

export async function fetchMemberVerifications(memberId) {
  const response = await fetch(`/api/members/${encodeURIComponent(memberId)}/verifications`, {
    credentials: 'same-origin',
    cache: 'no-store',
  })
  return parseResponse(response)
}
