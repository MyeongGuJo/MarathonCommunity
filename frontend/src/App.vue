<script setup>
import { computed, onMounted, provide, ref, watch } from 'vue'
import { RouterLink, RouterView, useRoute, useRouter } from 'vue-router'
import { authState, memberRequest, refreshSession } from './services/api'
import { useCalendar } from './services/calendar'
import { passportLoginTarget } from './router'
import PassportLoginDialog from './components/PassportLoginDialog.vue'

const route = useRoute()
const router = useRouter()

const currentPage = computed(() => route.meta.page || 'home')
const quickCalendar = useCalendar(computed(() => ['home', 'picks', 'ai'].includes(currentPage.value)))
provide('quickCalendar', quickCalendar)

const detailNav = ref('community')

provide('setDetailNav', (nav) => {
  detailNav.value = nav
})

const activeNav = computed(() => {
  if (currentPage.value === 'post') return detailNav.value

  if (['community', 'write', 'edit'].includes(currentPage.value)) {
    return route.path.startsWith('/community/free') ? 'free' : 'community'
  }

  if (currentPage.value === 'ai') return 'ai'
  if (currentPage.value === 'home') return 'home'
  return ''
})

watch(
  currentPage,
  (page) => {
    document.body.dataset.page = page
  },
  { immediate: true },
)

onMounted(() => {
  refreshSession().catch((error) => console.error('세션 확인 실패:', error))
})

async function logout() {
  try {
    await memberRequest('logout')
    await refreshSession()
    if (currentPage.value === 'passport') await router.replace('/')
    if (route.path.startsWith('/community/write') || route.path.startsWith('/community/free/write') || route.path.endsWith('/edit')) {
      await router.replace('/community')
    }
  } catch (error) {
    window.alert(error.message)
  }
}
</script>

<template>
  <div class="atlas-shell">
    <PassportLoginDialog v-if="passportLoginTarget" :destination="passportLoginTarget"
      @dismiss="passportLoginTarget = ''" />
    <header>
      <RouterLink to="/" class="logo">RUNCHELIN</RouterLink>
      <nav aria-label="주요 메뉴">
        <RouterLink to="/" :class="{ active: activeNav === 'home' }">홈</RouterLink>
        <RouterLink to="/picks" :class="{ active: currentPage === 'picks' }">맞춤 추천</RouterLink>
        <RouterLink to="/ai-chat" :class="{ active: activeNav === 'ai' }">런슐랭 가이드</RouterLink>
        <RouterLink to="/community" :class="{ active: activeNav === 'community' }">여행기</RouterLink>
        <RouterLink to="/community/free" :class="{ active: activeNav === 'free' }">자유게시판</RouterLink>
        <RouterLink to="/passport" :class="{ active: currentPage === 'passport' }">러너 여권</RouterLink>
      </nav>
      <div class="member-bar">
        <template v-if="authState.member">
          <RouterLink class="member-name" to="/passport/preferences" title="내 러닝 취향 수정">{{ authState.member.name }}님 ↗</RouterLink>
          <button type="button" class="member-logout" @click="logout">로그아웃</button>
        </template>
        <RouterLink v-else id="member" to="/account">로그인 / 회원가입</RouterLink>
      </div>
    </header>

    <main>
      <RouterView :key="currentPage === 'ai' ? authState.member?.id || 'guest' : undefined" />
    </main>

    <footer>
      <span>런슐랭 · 달리는 여행자를 위한 안내서</span>
      <RouterLink to="/community/write">여행기 쓰기 ↗</RouterLink>
    </footer>
  </div>
</template>
