
<template>
  <main>
    <p v-if="errorMessage">{{ errorMessage }}</p>
    <ul v-else>
      <li v-for="tour in tours" :key="tour.contentid">
        {{ tour.title }}
      </li>
    </ul>
  </main>
</template>

<script setup>
import { onMounted, ref } from 'vue';
import { ssafyapi } from '../../restapi';

const tours = ref([])
const errorMessage = ref('')
onMounted(async () => {
  try {
    const {data} = await ssafyapi.get('/tour/areaBasedList2', {
      params: {numOfRows: 12, pageNo: 1},
    })
    const items = data?.response?.body?.items?.item;
    tours.value = Array.isArray(items) ? items : items ? [items] : [];
  } catch (error) {
    errorMessage.value = '여행지 목록을 불러오지 못했습니다.'
    console.error(error)
  }
})
</script>
