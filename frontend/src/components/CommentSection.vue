<script setup>
import { ref, watch } from 'vue'
import { RouterLink } from 'vue-router'
import { authState, communityRequest } from '../services/api'

const props = defineProps({
  postId: { type: Number, required: true },
  parentId: { type: Number, default: null },
  closed: Boolean,
})
const emit = defineEmits(['count'])
const path = '/' + props.postId + '/comments'
const result = ref({ comments: [], page: 1, totalPages: 0 })
const loading = ref(false)
const error = ref('')
const expanded = ref(null)
let sequence = 0

async function load(page = 1) {
  const current = ++sequence
  const query = new URLSearchParams({ page })
  if (props.parentId) query.set('parentCommentId', props.parentId)
  loading.value = true
  error.value = ''
  try {
    const data = await communityRequest(path + '?' + query)
    if (sequence !== current) return
    result.value = data
    emit('count', data.totalCount)
  } catch (err) {
    if (sequence === current) error.value = err.message
  } finally {
    if (sequence === current) loading.value = false
  }
}

watch(() => authState.member?.id, () => load(), { immediate: true })
</script>

<template>
  <section class="discussion" :class="{ replies: parentId }" :aria-label="parentId ? '답글' : '댓글'">
    <h3 v-if="!parentId">댓글</h3>
    <p v-if="error" role="alert">{{ error }} <button @click="load(result.page)">다시 조회</button></p>
    <small v-else-if="loading" role="status">불러오는 중…</small>
    <small v-else-if="!result.comments.length">{{ parentId ? '아직 답글이 없습니다.' : '첫 댓글을 남겨 보세요.' }}</small>
    <div v-for="item in result.comments" :key="item.commentId" class="entry">
      <small v-if="item.deleted">삭제된 댓글입니다.</small>
      <template v-else>
        <strong>{{ item.authorName }}</strong>
        <small>{{ new Date(item.createdAt).toLocaleString('ko-KR') }}</small>
        <div class="body">{{ item.content }}</div>
      </template>
      <button v-if="!parentId && item.replyCount" :aria-expanded="expanded === item.commentId"
        @click="expanded = expanded === item.commentId ? null : item.commentId">
        {{ expanded === item.commentId ? '답글 접기' : '답글 ' + item.replyCount + '개 보기' }}
      </button>
      <CommentSection v-if="!parentId && expanded === item.commentId"
        :post-id="postId" :parent-id="item.commentId" :closed="item.deleted"
        @count="item.replyCount = $event" />
    </div>
    <div v-if="result.totalPages > 1" class="pager">
      <button :disabled="loading || result.page === 1" @click="load(result.page - 1)">이전</button>
      {{ result.page }} / {{ result.totalPages }}
      <button :disabled="loading || result.page === result.totalPages" @click="load(result.page + 1)">다음</button>
    </div>
  </section>
</template>

<style scoped>
.discussion { margin-top: 28px; border-top: 2px solid currentColor; padding: 16px 0; text-align: left; }
.replies { margin: 10px 0 0 12px; border: 0; border-left: 2px solid var(--red); padding: 0 0 0 16px; }
.entry { border-bottom: 1px solid #8884; padding: 14px 0; }
.entry:last-child { border: 0; }
.body { white-space: pre-wrap; overflow-wrap: anywhere; margin: 8px 0; line-height: 1.65; }
small { color: var(--muted); font-size: 12px; }
strong { margin-right: 12px; }
button { color: var(--red); background: none; border: 0; cursor: pointer; font: inherit; font-size: 13px; padding: 6px 8px 6px 0; }
button:disabled { opacity: .5; cursor: default; }
.pager { display: flex; justify-content: center; gap: 16px; align-items: center; }
</style>
