<script setup>
import { useRouter } from 'vue-router'

const props = defineProps({
  memberId: {
    type: [Number, String],
    default: null,
  },
  authorName: {
    type: String,
    default: '',
  },
})

const router = useRouter()

function openRunnerProfile() {
  if (props.memberId == null || props.memberId === '') return
  router.push({ name: 'runner-stamps', params: { memberId: props.memberId } })
}
</script>

<template>
  <button
    v-if="memberId != null && memberId !== ''"
    type="button"
    class="author-verification-link"
    :title="`${authorName}님의 완주 도장 보기`"
    @click.stop.prevent="openRunnerProfile"
  >
    {{ authorName }}
  </button>
  <span v-else>{{ authorName }}</span>
</template>

<style scoped>
.author-verification-link {
  display: inline;
  padding: 0;
  border: 0;
  background: none;
  color: inherit;
  font: inherit;
  font-weight: 700;
  text-decoration: underline;
  text-underline-offset: 2px;
  cursor: pointer;
}

.author-verification-link:hover {
  color: var(--red);
}
</style>
