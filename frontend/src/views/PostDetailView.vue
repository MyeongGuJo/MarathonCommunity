<script setup>
import { computed, onMounted, ref } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import { authState, communityRequest } from '../services/api'

const route = useRoute()
const router = useRouter()
const post = ref(null)
const loading = ref(true)
const errorMessage = ref('')
const deleting = ref(false)
const isOwner = computed(() => !!post.value && !!authState.member && Number(post.value.memberId) === Number(authState.member.id))

function isExternalHttpUrl(value) {
  if (!value) return false
  try {
    const url = new URL(value)
    return url.protocol === 'http:' || url.protocol === 'https:'
  } catch {
    return false
  }
}

async function loadPost() {
  loading.value = true
  errorMessage.value = ''
  try {
    post.value = await communityRequest(`/${route.params.postId}`)
  } catch (error) {
    errorMessage.value = error.message
  } finally {
    loading.value = false
  }
}

async function deletePost() {
  if (!window.confirm('게시글을 삭제하시겠습니까?')) return
  deleting.value = true
  try {
    await communityRequest(`/${route.params.postId}`, { method: 'DELETE' })
    await router.replace('/community')
  } catch (error) {
    window.alert(error.message)
  } finally {
    deleting.value = false
  }
}

onMounted(loadPost)
</script>

<template>
  <section class="content-width detail-page">
    <div class="detail-topline">
      <RouterLink class="back-link" to="/community">← 커뮤니티 목록</RouterLink>
      <span>COMMUNITY / POST</span>
    </div>
    <div v-if="loading" class="state-panel">게시글을 불러오고 있습니다.</div>
    <div v-else-if="errorMessage" class="state-panel state-error">{{ errorMessage }}</div>
    <article v-else-if="post" class="detail-card">
      <div class="detail-heading">
        <div class="detail-badges"><span class="region-pill">{{ post.region }}</span><span v-if="post.marathonId" class="linked-marathon-badge">마라톤 연결</span></div>
        <h1>{{ post.title }}</h1>
        <div class="detail-meta"><strong>{{ post.authorName }}</strong><span>{{ new Date(post.createdAt).toLocaleString('ko-KR') }}</span><span>조회 {{ post.viewCount }}</span></div>
      </div>

      <section v-if="post.marathonSummary" class="marathon-summary-card">
        <div class="marathon-summary-icon">RUN</div>
        <div class="marathon-summary-copy">
          <span class="summary-kicker">RELATED MARATHON</span>
          <h2>
            <RouterLink class="summary-title-link" :to="`/marathons/${post.marathonSummary.marathonId}`">
              {{ post.marathonSummary.name }}
            </RouterLink>
          </h2>
          <p>
            <span v-if="post.marathonSummary.eventDate">{{ new Date(`${post.marathonSummary.eventDate}T00:00:00`).toLocaleDateString('ko-KR') }}</span>
            <span v-if="post.marathonSummary.location"> · {{ post.marathonSummary.location }}</span>
          </p>
        </div>
        <div class="summary-actions">
          <RouterLink class="summary-link summary-detail-link" :to="`/marathons/${post.marathonSummary.marathonId}`">대회 상세 →</RouterLink>
          <a v-if="isExternalHttpUrl(post.marathonSummary.detailUrl)" class="summary-link" :href="post.marathonSummary.detailUrl" target="_blank" rel="noopener noreferrer">공식 홈페이지 ↗</a>
        </div>
      </section>
      <section v-else-if="post.marathonId" class="marathon-summary-pending">
        <span>◎</span><p>연결된 마라톤 정보를 찾을 수 없습니다. 대회 데이터 상태를 확인해 주세요.</p>
      </section>
      <div class="detail-content">{{ post.content }}</div>
      <div class="detail-footer">
        <RouterLink class="button button-quiet" to="/community">목록으로</RouterLink>
        <div v-if="isOwner" class="detail-owner-actions">
          <RouterLink class="button button-outline" :to="`/community/posts/${post.postId}/edit`">수정</RouterLink>
          <button class="button button-danger" :disabled="deleting" @click="deletePost">{{ deleting ? '삭제 중...' : '삭제' }}</button>
        </div>
      </div>
    </article>
  </section>
</template>
