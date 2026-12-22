<script setup>
import CommentForm from './CommentForm.vue'
import { ref, watch } from 'vue'
import { RouterLink } from 'vue-router'
import { authState, communityRequest } from '../services/api'

const props = defineProps({
  postId: { type: Number, required: true },
  parentId: { type: Number, default: null },
  closed: Boolean,
  startWriting: Boolean,
})
const emit = defineEmits(['count', 'commentCount', 'cancel'])
const path = '/' + props.postId + '/comments'
const result = ref({ comments: [], page: 1, totalPages: 0 })
const loading = ref(false)
const error = ref('')
const expanded = ref(null)
const busy = ref(false)
const revision = ref(0)
const editing = ref(null)
const writing = ref(props.startWriting)
const clock = new Intl.DateTimeFormat('ko-KR', { hour: '2-digit', minute: '2-digit', hour12: false })
const date = new Intl.DateTimeFormat('ko-KR', { dateStyle: 'medium', timeStyle: 'short' })
const formatTime = value => clock.format(new Date(value))

function cancelReply() {
  writing.value = false
  if (!result.value.totalCount) emit('cancel')
}

function closeMenu(event) {
  if (!event.currentTarget.contains(event.relatedTarget)) event.currentTarget.open = false
}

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
    if (result.value.page !== data.page) {
      editing.value = null
      expanded.value = null
    }
    result.value = data
    emit('count', data.totalCount)
    if (data.commentCount != null) emit('commentCount', data.commentCount)
  } catch (err) {
    if (sequence === current) error.value = err.message
  } finally {
    if (sequence === current) loading.value = false
  }
}

async function save(content, id = null, method = 'POST') {
  if (busy.value) return
  busy.value = true
  error.value = ''
  try {
    const body = method === 'POST' ? { content, parentCommentId: props.parentId }
      : method === 'PATCH' ? { content } : undefined
    await communityRequest(path + (id ? '/' + id : ''), { method, body })
    if (method === 'POST') {
      revision.value++
      writing.value = false
    }
    editing.value = null
    // 새 댓글은 마지막 페이지에 표시된다. 서버에서 실제 마지막 페이지로 보정한다.
    await load(method === 'POST' ? result.value.totalPages + 1 : result.value.page)
  } catch (err) {
    error.value = err.message
  } finally {
    busy.value = false
  }
}

function remove(id) {
  if (window.confirm('댓글을 삭제하시겠습니까?')) save(undefined, id, 'DELETE')
}

watch(() => authState.member?.id, () => {
  editing.value = null
  expanded.value = null
  revision.value++
  load()
}, { immediate: true })
</script>

<template>
  <section class="discussion" :class="{ replies: parentId }" :aria-label="parentId ? '답글' : '댓글'">
    <template v-if="!parentId">
      <h3>댓글 {{ result.commentCount ?? result.totalCount }}</h3>
      <CommentForm v-if="authState.member" v-show="!editing" :key="revision" :busy="busy"
        label="댓글 등록" @save="save($event)" />
      <RouterLink v-else to="/account" class="login-prompt">
        <span class="login-prompt-writing">
          <svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true">
            <path fill="currentColor" d="M3 17 16 4l4 4L7 21l-5 1zm14-14 1-1a2 2 0 0 1 3 0l1 1a2 2 0 0 1 0 3l-1 1z"/>
          </svg>
          <span class="login-prompt-placeholder">로그인 후 댓글을 남겨 보세요.</span>
        </span>
        <span class="login-prompt-controls">
          <small>클릭하면 로그인 페이지로 이동합니다</small>
          <span class="login-prompt-btn">로그인 ↗</span>
        </span>
      </RouterLink>
    </template>
    <div v-if="error" role="alert">{{ error }} <button @click="load(result.page)">다시 조회</button></div>
    <small v-else-if="loading" role="status">불러오는 중…</small>
    <small v-else-if="!result.comments.length && !parentId">첫 댓글을 남겨 보세요.</small>

    <div v-for="item in result.comments" :key="item.commentId" class="entry">
      <span v-if="parentId" class="turn" aria-hidden="true">↳</span>
      <div class="comment-content">
        <div class="byline">
          <small v-if="item.deleted">삭제된 댓글입니다.</small>
          <div v-else class="author">
            <strong>{{ item.authorName }}</strong>
            <time v-if="item.createdAt" :datetime="item.createdAt" :title="date.format(new Date(item.createdAt))">
              {{ formatTime(item.createdAt) }}
            </time>
          </div>
          <button v-if="!parentId && (item.replyCount || (!item.deleted && authState.member) || expanded === item.commentId)"
            class="toggle" :aria-expanded="expanded === item.commentId"
            @click="expanded = expanded === item.commentId ? null : item.commentId">
            {{ item.replyCount ? '답글 ' + item.replyCount + '개 ' + (expanded === item.commentId ? '접기' : '보기')
              : expanded === item.commentId ? '답글 접기' : '답글' }}
          </button>
          <details v-if="!item.deleted && (item.canEdit || item.canDelete) && editing !== item.commentId"
            class="actions" @focusout="closeMenu" @keydown.esc="$event.currentTarget.open = false">
            <summary :aria-label="item.authorName + ' 댓글 관리'">•••</summary>
            <div @click="$event.currentTarget.parentElement.open = false">
              <button v-if="item.canEdit" :disabled="busy" @click="editing = item.commentId">수정</button>
              <button v-if="item.canDelete" :disabled="busy" @click="remove(item.commentId)">삭제</button>
            </div>
          </details>
        </div>
        <template v-if="!item.deleted">
          <CommentForm v-if="editing === item.commentId" label="수정 완료" :initial="item.content"
            :busy="busy" @cancel="editing = null" @save="save($event, item.commentId, 'PATCH')" />
          <div v-else class="body">{{ item.content }}</div>
        </template>
        <CommentSection v-if="!parentId && expanded === item.commentId"
          :post-id="postId" :parent-id="item.commentId" :closed="item.deleted"
          :start-writing="!item.replyCount" @cancel="expanded = null"
          @count="item.replyCount = $event"
          @comment-count="result.commentCount = $event" />
      </div>
    </div>
    <div v-if="result.totalPages > 1" class="pager">
      <button :disabled="loading || busy || result.page === 1" @click="load(result.page - 1)">이전</button>
      {{ result.page }} / {{ result.totalPages }}
      <button :disabled="loading || busy || result.page === result.totalPages" @click="load(result.page + 1)">다음</button>
    </div>
    <template v-if="parentId && authState.member && !closed && !editing">
      <CommentForm v-if="writing" reply :busy="busy" label="답글 등록"
        @cancel="cancelReply" @save="save($event)" />
      <button v-else @click="writing = true">답글 쓰기</button>
    </template>
    <div v-if="!parentId" class="endmark" aria-hidden="true">✳</div>
  </section>
</template>
<style scoped>
.discussion { margin-top: 28px; text-align: left; color: var(--ink); font: 15px/1.65 var(--sans); }
.discussion h3 {
  display: flex;
  align-items: center;
  gap: 16px;
  margin: 0 0 16px;
  font-size: 22px;
}
.discussion h3::after { content: ''; flex: 1; height: 1px; background: var(--line); }
.login-prompt {
  display: block;
  margin: 12px 0 18px;
  border: 1px solid #ab9876;
  background: var(--paper-bright);
  padding: 12px 16px 10px;
  color: var(--ink);
  transition: border-color 0.15s ease, box-shadow 0.15s ease;
}
.login-prompt:hover {
  color: var(--ink);
  border-color: var(--red);
  box-shadow: 0 2px 8px rgba(146, 46, 36, 0.08);
}
.login-prompt-writing {
  display: flex;
  align-items: center;
  gap: 10px;
  border-bottom: 1px dashed var(--line);
  padding-bottom: 8px;
}
.login-prompt-writing svg { flex: none; color: var(--pine); }
.login-prompt-placeholder { font: 16px/1.6 var(--serif); color: var(--muted); }
.login-prompt:hover .login-prompt-placeholder { color: var(--ink); }
.login-prompt-controls {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-top: 8px;
}
.login-prompt-btn {
  padding: 7px 16px;
  background: var(--ink);
  color: var(--paper-bright);
  font-size: 14px;
  font-weight: 700;
  white-space: nowrap;
  transition: background-color 0.15s ease;
}
.login-prompt:hover .login-prompt-btn { background: var(--red); }
.login-prompt + .entry { border-top: 1px solid var(--line); }
.entry { padding: 8px 0; }
.entry + .entry { border-top: 1px solid var(--line); }
.comment-content { min-width: 0; overflow-wrap: anywhere; }
.byline, .author { display: flex; align-items: center; gap: 0 10px; }
.byline { min-height: 26px; }
.author, .byline > small { margin-right: auto; min-width: 0; flex-wrap: wrap; }
.author strong { font-size: 15px; }
time, small { font-size: 13px; color: var(--muted); }
time { white-space: nowrap; font-variant-numeric: tabular-nums; }
.body { white-space: pre-wrap; margin-top: 1px; line-height: 1.55; font-size: 16px; }
button { font-size: 13px; font-weight: 700; padding: 5px 0; }
.toggle { flex: none; color: var(--pine); padding: 2px 0; }
.replies { margin: 8px 0 0; padding: 0 14px; background: var(--paper-soft); }
.replies > .entry { display: grid; grid-template-columns: 28px minmax(0,1fr); padding: 7px 0; }
.replies > .entry + .entry { border-top-style: dashed; }
.turn { font: 20px/1.3 var(--serif); color: var(--pine); }
.replies > button { color: var(--pine); margin-left: 28px; }
.replies:has(> form) { padding-block: 1px; }
.byline .actions { position: relative; flex: none; margin: 0; }
.actions summary { list-style: none; text-align: center; width: 28px; line-height: 26px; letter-spacing: 2px; color: var(--muted); }
.actions summary::-webkit-details-marker { display: none; }
.actions > div { position: absolute; right: 0; z-index: 2; display: flex; background: var(--paper-bright); border: 1px solid var(--line); box-shadow: 0 3px 10px #34251214; }
.actions button { width: 64px; padding: 9px; }
.actions button:hover { background: var(--paper-soft); }
.pager, .endmark { display: flex; align-items: center; justify-content: center; gap: 18px; }
.endmark { margin-top: 16px; color: var(--pine); font-size: 21px; }
.endmark::before, .endmark::after { content: ''; height: 1px; background: currentColor; flex: 1; }
[role=alert] { color: var(--red); }
@media (max-width: 540px) {
  .login-prompt { padding: 10px; }
  .login-prompt-btn { padding: 7px 12px; }
  .replies { padding-inline: 9px; }
  .replies > .entry { grid-template-columns: 20px minmax(0,1fr); }
  .replies > button { margin-left: 20px; }
  .byline, .author { gap: 0 7px; }
  .toggle, .actions summary { min-height: 32px; line-height: 28px; }
  .body { font-size: 15px; }
}
</style>
