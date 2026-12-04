<template>
  <header>
    <nav class="nav">
      <RouterLink :to="{name: 'search'}" class="logo">EnjoyTrip</RouterLink>

      <div class="nav-right">
        <RouterLink :to="{ name: 'qna' }">Q&A</RouterLink>
        <span id="memberName">{{ currentMember ? `${currentMember.name}님` : '비회원' }}</span>
        <button v-if="currentMember" id="logoutButton" type="button" @click="handleLogout">로그아웃</button>
        <a v-else href="#account" id="accountLink">로그인</a>
      </div>
    </nav>
  </header>

  <RouterView />

  <footer>
    EnjoyTrip · 대한민국 국내 여행 탐색 서비스
  </footer>
</template>

<script setup>
import { onMounted } from 'vue'
import { RouterLink, RouterView } from 'vue-router'
import { useMember } from '@/composables/useMember'

const { currentMember, loadSession, logout } = useMember()

async function handleLogout() {
  try {
    await logout()
    alert('로그아웃되었습니다.')
  } catch (error) {
    alert(error.message)
  }
}

onMounted(() => {
  loadSession().catch((error) => {
    console.error('세션 확인 실패:', error)
  })
})
</script>


<style scoped>
header {
  height: 68px;
  background: white;
  border-bottom: 1px solid #e5e9ef;
}

.nav {
  max-width: 1100px;
  height: 100%;
  margin: auto;
  padding: 0 20px;
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.logo {
  font-size: 23px;
  font-weight: 800;
  color: #2563eb;
  text-decoration: none;
}

.nav-right {
  display: flex;
  align-items: center;
  gap: 12px;
}

.nav-right button {
  border: 0;
  background: transparent;
  padding: 9px 12px;
}

footer {
  padding: 25px;
  text-align: center;
  background: #1e293b;
  color: white;
  font-size: 13px;
}
</style>
