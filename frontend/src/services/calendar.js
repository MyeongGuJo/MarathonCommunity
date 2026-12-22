import { ref, watch } from 'vue'
import { authState, calendarRequest } from './api'

export function useCalendar() {
  const ids = ref([])
  const pending = ref(false)
  const error = ref('')
  const ready = ref(false)
  let version = 0

  async function update(id) {
    const current = ++version
    pending.value = true
    error.value = ''
    try {
      const result = await calendarRequest(id, ids.value.includes(id))
      if (current === version) {
        ids.value = result
        ready.value = true
      }
    } catch (e) {
      if (current === version) {
        error.value = e.message
        ready.value = false
      }
    } finally {
      if (current === version) pending.value = false
    }
  }

  watch(() => authState.member?.id, member => {
    version++
    ids.value = []
    ready.value = pending.value = false
    error.value = ''
    if (member) update()
  }, { immediate: true })

  return { ids, ready, pending, error, update }
}
