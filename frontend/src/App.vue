<script setup>
import { onMounted } from 'vue'
import { RouterLink, RouterView, useRoute } from 'vue-router'
import { authState, memberRequest, refreshSession } from './services/api'

const route = useRoute()

onMounted(() => {
  refreshSession().catch((error) => console.error('세션 확인 실패:', error))
})

async function logout() {
  try {
    await memberRequest('logout')
    await refreshSession()
    if (route.path.startsWith('/community/write') || route.path.endsWith('/edit')) {
      window.location.href = '/community'
    }
  } catch (error) {
    window.alert(error.message)
  }
}
</script>

<template>
  <RouterView v-if="route.meta.standaloneLayout" />
  <div v-else class="app-shell">
    <header class="site-header">
      <div class="nav-wrap">
        <RouterLink class="brand" to="/">
          <span class="brand-mark">M</span>
          <span>마라토너</span>
        </RouterLink>
        <nav class="main-nav" aria-label="주요 메뉴">
          <RouterLink to="/community">커뮤니티</RouterLink>
          <RouterLink to="/ai-chat">AI 대회 추천</RouterLink>
          <a href="/#about">서비스 소개</a>
        </nav>
        <div class="nav-actions">
          <template v-if="authState.member">
            <span class="nav-member">{{ authState.member.name }}님</span>
            <button class="button button-quiet button-small" @click="logout">로그아웃</button>
          </template>
          <RouterLink v-else class="button button-dark button-small" to="/account">로그인 / 회원가입</RouterLink>
          <RouterLink class="button button-accent button-small write-shortcut" to="/community/write">글쓰기 <span>↗</span></RouterLink>
        </div>
      </div>
    </header>

    <main>
      <RouterView />
    </main>

    <footer class="site-footer">
      <div class="footer-inner">
        <RouterLink class="brand brand-footer" to="/"><span class="brand-mark">M</span><span>마라토너</span></RouterLink>
        <p>함께 달리고, 함께 나누는 러너 커뮤니티</p>
        <span>RUN TOGETHER · MARATHONER</span>
      </div>
    </footer>
  </div>
</template>
