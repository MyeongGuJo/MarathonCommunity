<script setup>
import { computed, onMounted, ref } from 'vue'
import { ssafyapi } from '../../restapi'
import { useMember } from '@/composables/useMember'

const { currentMember, csrfToken, loadSession } = useMember()
const posts = ref([])
const selected = ref(null)
const replies = ref([])
const replyContent = ref('')
const repliesNeedRefresh = ref(false)
const editing = ref(false)
const title = ref('')
const content = ref('')
const busy = ref(false)
const error = ref('')
const notice = ref('')
const ownsPost = computed(() => selected.value && currentMember.value?.id === selected.value.authorId)
const dateFormat = new Intl.DateTimeFormat('ko-KR', { dateStyle: 'medium', timeStyle: 'short' })

function formatDate(createdAt) {
  return dateFormat.format(new Date(createdAt))
}

async function run(action) {
  if (busy.value) return
  busy.value = true
  error.value = ''
  notice.value = ''
  try {
    await action()
  } catch (cause) {
    error.value = cause.response?.data?.message || '요청에 실패했습니다. 다시 시도해 주세요.'
  } finally {
    busy.value = false
  }
}

async function loadPosts() {
  const { data } = await ssafyapi.get('/qna')
  posts.value = data
}

async function loadPost(id) {
  const { data } = await ssafyapi.get(`/qna/${id}`)
  await loadReplies(id)
  replyContent.value = ''
  selected.value = data
}

async function loadReplies(id) {
  const { data } = await ssafyapi.get(`/qna/${id}/replies`)
  replies.value = data
  repliesNeedRefresh.value = false
}

function saveReply() {
  const content = replyContent.value.trim()
  if (!content) {
    error.value = '답글 내용을 입력해 주세요.'
    return
  }
  return run(async () => {
    const id = selected.value.id
    await ssafyapi.post(`/qna/${id}/replies`, { content }, await requestConfig())
    replyContent.value = ''
    repliesNeedRefresh.value = true
    notice.value = '답글을 등록했습니다.'
    await loadReplies(id)
  })
}

function startEditing(post = null) {
  error.value = ''
  notice.value = ''
  selected.value = post
  title.value = post?.title || ''
  content.value = post?.content || ''
  editing.value = true
}

async function requestConfig() {
  if (!csrfToken.value) await loadSession()
  return { headers: { 'X-CSRF-Token': csrfToken.value } }
}

function savePost() {
  if (!title.value.trim() || !content.value.trim()) {
    error.value = '제목과 내용을 입력해 주세요.'
    return
  }
  return run(async () => {
    const config = await requestConfig()
    const input = { title: title.value, content: content.value }
    const id = selected.value?.id
    if (id) {
      await ssafyapi.put(`/qna/${id}`, input, config)
      selected.value = { ...selected.value, title: input.title.trim(), content: input.content.trim() }
    } else {
      await ssafyapi.post('/qna', input, config)
    }
    editing.value = false
    notice.value = id ? '질문을 수정했습니다.' : '질문을 등록했습니다.'
    await loadPosts()
  })
}

function deletePost() {
  if (!window.confirm('이 질문을 삭제할까요?')) return
  return run(async () => {
    await ssafyapi.delete(`/qna/${selected.value.id}`, await requestConfig())
    selected.value = null
    notice.value = '질문을 삭제했습니다.'
    await loadPosts()
  })
}

function showList() {
  selected.value = null
  error.value = ''
  notice.value = ''
}

onMounted(() => run(loadPosts))
</script>

<template>
  <section class="qna" :aria-busy="busy">
    <header>
      <h2>Q&A 게시판</h2>
      <button v-if="currentMember && !selected && !editing" type="button" class="primary"
              :disabled="busy" @click="startEditing()">질문 등록</button>
    </header>
    <p v-if="error" class="error" role="alert">{{ error }}</p>
    <p v-if="notice" role="status">{{ notice }}</p>
    <p v-if="busy" role="status">처리 중입니다…</p>

    <form v-if="editing" @submit.prevent="savePost">
      <label>제목 <input v-model="title" required maxlength="120" :disabled="busy"></label>
      <label>내용 <textarea v-model="content" required maxlength="5000" rows="8"
                           :disabled="busy"></textarea></label>
      <div class="actions">
        <button type="submit" class="primary" :disabled="busy || !currentMember">저장</button>
        <button type="button" :disabled="busy" @click="editing = false">취소</button>
      </div>
    </form>

    <article v-else-if="selected">
      <h3>{{ selected.title }}</h3>
      <p class="meta">{{ selected.authorName }} · {{ formatDate(selected.createdAt) }}</p>
      <p class="content">{{ selected.content }}</p>
      <div class="actions">
        <button type="button" :disabled="busy" @click="showList">목록</button>
        <template v-if="ownsPost">
          <button type="button" :disabled="busy" @click="startEditing(selected)">수정</button>
          <button type="button" :disabled="busy" @click="deletePost">삭제</button>
        </template>
      </div>
      <section class="replies">
        <h4>답글</h4>
        <button v-if="repliesNeedRefresh" type="button" :disabled="busy"
                @click="run(() => loadReplies(selected.id))">답글 다시 불러오기</button>
        <p v-if="replies.length === 0">등록된 답글이 없습니다.</p>
        <ul v-else class="reply-list">
          <li v-for="reply in replies" :key="reply.id">
            <p class="meta">{{ reply.authorName }} · {{ formatDate(reply.createdAt) }}</p>
            <p class="reply-content">{{ reply.content }}</p>
          </li>
        </ul>
        <form v-if="currentMember" @submit.prevent="saveReply">
          <label>답글 내용
            <textarea v-model="replyContent" required maxlength="2000" rows="3" :disabled="busy"></textarea>
          </label>
          <div class="actions">
            <button type="submit" class="primary" :disabled="busy">답글 등록</button>
          </div>
        </form>
        <p v-else>답글을 남기려면 <a href="#account">로그인</a>해 주세요.</p>
      </section>
    </article>

    <template v-else>
      <p v-if="!currentMember">질문을 등록하려면 <a href="#account">로그인</a>해 주세요.</p>
      <button v-if="error" type="button" :disabled="busy" @click="run(loadPosts)">다시 불러오기</button>
      <p v-else-if="!busy && posts.length === 0">등록된 질문이 없습니다.</p>
      <ul v-if="posts.length" class="post-list">
        <li v-for="post in posts" :key="post.id">
          <button type="button" :disabled="busy" @click="run(() => loadPost(post.id))">
            <strong>{{ post.title }}</strong>
            <span class="meta">{{ post.authorName }} · {{ formatDate(post.createdAt) }}</span>
          </button>
        </li>
      </ul>
    </template>
  </section>
</template>

<style scoped>
.qna {
  margin-bottom: 28px;
  padding: clamp(16px, 4vw, 28px);
  border: 1px solid #e5e9ef;
  border-radius: 16px;
  color: #1e293b;
  background: #fff;
}
.qna header, .actions { display: flex; align-items: center; gap: 10px; }
.qna header { justify-content: space-between; flex-wrap: wrap; margin-bottom: 12px; }
.qna form, .qna label { display: grid; gap: 8px; }
.qna form { gap: 16px; }
.qna input, .qna textarea, .qna button {
  font: inherit;
  border: 1px solid #cbd5e1;
  border-radius: 8px;
  padding: 9px 12px;
}
.qna button { color: #1e293b; background: #fff; cursor: pointer; }
.qna button:disabled { opacity: .6; cursor: wait; }
.qna .primary { background: #2563eb; color: #fff; border-color: #2563eb; }
.qna textarea { resize: vertical; }
.post-list { padding: 0; list-style: none; }
.post-list li { border-bottom: 1px solid #e5e9ef; }
.post-list button {
  display: grid;
  gap: 4px;
  width: 100%;
  text-align: left;
  border: 0;
  overflow-wrap: anywhere;
}
.post-list button:hover { background: #f1f5f9; }
.meta { color: #475569; font-size: .875rem; }
.content { white-space: pre-wrap; margin: 20px 0; }
.content, article h3 { overflow-wrap: anywhere; }
.replies { margin-top: 24px; padding-top: 16px; border-top: 1px solid #e5e9ef; }
.reply-list { padding: 0; list-style: none; }
.reply-list li { padding: 12px 0; border-bottom: 1px solid #e5e9ef; }
.reply-content { margin: 4px 0 0; white-space: pre-wrap; overflow-wrap: anywhere; }
.error { color: #b91c1c; }
</style>
