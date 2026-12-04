import { ref } from 'vue'
import { ssafyapi } from '../../restapi'

const currentMember = ref(null)
const csrfToken = ref(null)

async function loadSession() {
  const { data } = await ssafyapi.get('/members/session', {
    withCredentials: true,
  })
  csrfToken.value = data.csrf
  currentMember.value = data.member ?? null
  return data
}

async function memberRequest(path, values = {}) {
  if (!csrfToken.value) {
    await loadSession()
  }

  try {
    const { data } = await ssafyapi.post(
      `/members/${path}`,
      new URLSearchParams(values),
      {
        withCredentials: true,
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'X-CSRF-Token': csrfToken.value,
        },
      },
    )
    return data
  } catch (error) {
    const message =
      error?.response?.data?.message || '요청에 실패했습니다.'
    throw new Error(message)
  }
}

async function login(email, password) {
  await memberRequest('login', { email, password })
  await loadSession()
}

async function signup(name, email, password) {
  await memberRequest('signup', { name, email, password })
  await loadSession()
}

async function logout() {
  await memberRequest('logout')
  await loadSession()
}

export function useMember() {
  return {
    currentMember,
    csrfToken,
    loadSession,
    login,
    signup,
    logout,
  }
}
