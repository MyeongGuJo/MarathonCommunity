<script setup>
import { computed } from 'vue'
import { RouterLink } from 'vue-router'
import { authState } from '../services/api'

const greeting = computed(() => authState.member ? `${authState.member.name}님, 오늘도 좋은 러닝 되세요.` : '당신의 다음 러닝, 마라토너와 함께.')
const featuredRegions = [
  { name: '서울', en: 'SEOUL' },
  { name: '부산', en: 'BUSAN' },
  { name: '경기', en: 'GYEONGGI' },
  { name: '강원', en: 'GANGWON' },
  { name: '제주', en: 'JEJU' },
  { name: '전국', en: 'ALL REGIONS' },
]
</script>

<template>
  <section class="hero-section">
    <div class="hero-inner content-width">
      <div class="hero-copy">
        <p class="eyebrow eyebrow-light">RUN TOGETHER, REMEMBER FOREVER</p>
        <h1>달리는 순간을<br /><em>우리의 이야기</em>로.</h1>
        <p class="hero-description">대회 경험과 러닝 노하우를 나누고, 같은 지역의 러너들과 연결되는 마라톤 커뮤니티입니다.</p>
        <div class="hero-actions">
          <RouterLink class="button button-accent button-large" to="/community">커뮤니티 둘러보기 <span>↗</span></RouterLink>
          <RouterLink class="button button-hero-secondary button-large" to="/ai-chat">AI 대회 추천 받기 <span>↗</span></RouterLink>
          <RouterLink class="hero-text-link" :to="authState.member ? '/community/write' : '/account'">{{ greeting }}</RouterLink>
        </div>
      </div>
      <div class="hero-graphic" aria-hidden="true">
        <div class="track-ring ring-one"></div>
        <div class="track-ring ring-two"></div>
        <div class="track-ring ring-three"></div>
        <div class="runner-number">42.195<span>KM</span></div>
        <div class="graphic-caption">EVERY RUN<br />HAS A STORY</div>
        <div class="graphic-sticker">RUN<br />YOUR<br />WAY</div>
      </div>
    </div>
    <div class="hero-bottomline content-width"><span>SHARE YOUR PACE</span><span>FIND YOUR PEOPLE</span><span>MAKE YOUR RECORD</span></div>
  </section>

  <section class="home-section content-width" id="about">
    <div class="section-heading">
      <div>
        <p class="eyebrow">WHAT IS MARATHONER</p>
        <h2>러너에게 필요한 이야기를<br />한곳에서 나눕니다.</h2>
      </div>
      <p class="section-lead">기록을 공유하는 것부터 다음 대회를 준비하는 일까지.<br />마라톤을 즐기는 사람들이 함께 만드는 공간입니다.</p>
    </div>
    <div class="feature-grid">
      <RouterLink class="feature-card" to="/community">
        <span class="feature-index">01 / COMMUNITY</span>
        <span class="feature-icon">↗</span>
        <h3>지역별 러너 커뮤니티</h3>
        <p>지역별 게시글에서 대회 후기와 훈련 팁, 러닝 정보를 확인하고 나눠보세요.</p>
        <span class="feature-link">커뮤니티 바로가기 →</span>
      </RouterLink>
      <div class="feature-card feature-card-muted">
        <span class="feature-index">02 / MARATHON</span>
        <span class="feature-icon">◎</span>
        <h3>마라톤 대회와 게시글</h3>
        <p>대회 정보가 연결되면 관련 커뮤니티 게시글에서 대회 요약 정보를 함께 확인할 수 있습니다.</p>
        <span class="feature-link">대회 데이터 연동 준비 중</span>
      </div>
      <div class="feature-card feature-card-muted">
        <span class="feature-index">03 / RUNNER STORIES</span>
        <span class="feature-icon">✳</span>
        <h3>러너들의 경험 공유</h3>
        <p>대회 참가 후기와 훈련 과정, 지역 러닝 정보를 자유롭게 나눠보세요.</p>
        <span class="feature-link">지금 참여하기</span>
      </div>
    </div>
  </section>

  <section class="region-section">
    <div class="content-width">
      <div class="section-heading compact-heading">
        <div>
          <p class="eyebrow">RUN IN YOUR AREA</p>
          <h2>어느 지역에서 달리고 있나요?</h2>
        </div>
        <RouterLink class="plain-link" to="/community">전체 게시글 보기 ↗</RouterLink>
      </div>
      <div class="region-grid">
        <RouterLink v-for="region in featuredRegions" :key="region.name" :to="{ path: '/community', query: region.name === '전국' ? {} : { region: region.name } }">
          {{ region.name }} <span>{{ region.en }}</span>
        </RouterLink>
      </div>
    </div>
  </section>
</template>
