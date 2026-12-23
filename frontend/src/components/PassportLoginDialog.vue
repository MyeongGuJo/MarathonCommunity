<script setup>
import { onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'

const props = defineProps({ destination: { type: String, required: true } })
const emit = defineEmits(['dismiss'])
const router = useRouter()
const dialog = ref(null)

onMounted(() => dialog.value.showModal())

function login() {
  const redirect = props.destination
  dialog.value.close()
  router.push({ path: '/account', query: { redirect } })
}
</script>

<template>
  <dialog ref="dialog" aria-labelledby="passport-title" aria-describedby="passport-description"
    @close="emit('dismiss')" @click.self="dialog.close()">
    <div class="paper">
      <small>RUNCHELIN · RUNNER’S PASSPORT</small>
      <h2 id="passport-title">러너 여권은 로그인이 필요해요</h2>
      <p id="passport-description">로그인하면 내 완주 도장과 저장한 대회를 확인하고 러닝 취향을 설정할 수 있어요.</p>
      <div class="actions">
        <button class="btn" autofocus @click="dialog.close()">취소</button>
        <button class="btn primary" @click="login">로그인하기</button>
      </div>
    </div>
  </dialog>
</template>

<style scoped>
dialog {
  width: min(430px, 92vw); padding: 0; margin: auto; background: var(--paper);
  color: var(--ink); border: 5px solid var(--red-deep); border-radius: 8px;
  box-shadow: 0 5px var(--line), 0 18px 40px #291a1433; word-break: keep-all;
}
dialog::backdrop { background: #271a1280; }
.paper { padding: 32px; outline: 1px solid var(--line); outline-offset: -10px; }
small { font: bold 12px Georgia, serif; letter-spacing: .08em; color: var(--red-deep); }
.paper h2 { margin: 16px 0 10px; font: bold 21px/1.45 var(--serif); }
.paper p { font-size: 14px; color: var(--muted); }
.actions { display: flex; justify-content: flex-end; gap: 10px; margin-top: 24px; }
</style>
