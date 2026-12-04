<script setup>
import { RouterLink, RouterView } from 'vue-router'
</script>

<template>
  <header>
    <nav class="nav">
      <RouterLink :to="{name: 'search'}" class="logo">EnjoyTrip</RouterLink>

      <div class="nav-right">
        <span id="memberName">비회원</span>
        <button id="logoutButton" hidden>로그아웃</button>
        <a href="#account" id="accountLink">로그인</a>
      </div>
    </nav>
  </header>

  <RouterView />

  <footer>
    EnjoyTrip · 대한민국 국내 여행 탐색 서비스
  </footer>
</template>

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
