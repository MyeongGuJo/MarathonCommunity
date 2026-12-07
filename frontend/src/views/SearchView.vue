<template>
    <div>

    <!-- 여행지 검색 -->
    <section id="explore">
        <div class="container">

            <div class="section-title">
                <h2>여행지 탐색</h2>
                <p>원하는 지역과 여행 유형을 선택하세요.</p>
            </div>

            <form class="search-box" @submit.prevent="searchTour">
                <select v-model="region">
                    <option v-for="r in regions" :key="r.code" :value="r.code">
                        {{ r.name }}
                    </option>
                </select>

                <select v-model="type">
                    <option v-for="t in types" :key="t.code" :value="t.code">
                        {{ t.name }}
                    </option>
                </select>

                <button type="submit" class="primary">
                    검색하기
                </button>

            </form>

            <div v-if="tours.length === 0" class="result-info" id="resultInfo">
                여행지를 검색해 주세요.
            </div>
            <div v-else>
                <div class="result-info">
                    검색 결과 {{ tours.length }}건
                </div>
                <div class="result-list" id="resultList"> 
                    <TravelCard v-for="tour in tours" :key="tour.contentid" :tour="tour"/>
                </div>
            </div>

        </div>
    </section>

    </div>
</template>

<script setup>
import { ref } from 'vue';
import { ssafyapi } from '../../restapi';
import TravelCard from '@/components/TravelCard.vue';

const region = ref('');
const type = ref('');
const tours = ref([]);

const regions = [
    { code: '', name: '전국' },
    { code: '11', name: '서울' },
    { code: '26', name: '부산' },
    { code: '27', name: '대구' },
    { code: '28', name: '인천' },
    { code: '29', name: '광주' },
    { code: '30', name: '대전' },
    { code: '31', name: '울산' },
    { code: '36', name: '세종' },
    { code: '41', name: '경기' },
    { code: '42', name: '강원' },
    { code: '43', name: '충북' },
    { code: '44', name: '충남' },
    { code: '45', name: '전북' },
    { code: '46', name: '전남' },
    { code: '47', name: '경북' },
    { code: '48', name: '경남' },
    { code: '50', name: '제주' },
];
const types = [
    { code: '', name: '전체 테마' },
    { code: '12', name: '관광지' },
    { code: '32', name: '숙박' },
    { code: '39', name: '음식점' },
    { code: '14', name: '문화시설' },
    { code: '15', name: '공연·축제' },
    { code: '25', name: '여행코스' },
    { code: '38', name: '쇼핑' },
];

const errorMessage = ref('');

const searchTour = async () => {
    console.log(region.value, type.value);
    try {
        const params = {numOfRows: 12, pageNo: 1};
        if(region.value) params.lDongRegnCd = region.value;
        if(type.value) params.contentTypeId = type.value;
        const {data} = await ssafyapi.get('/tour/areaBasedList2', {params})
        const items = data?.response?.body?.items?.item;
        tours.value = Array.isArray(items) ? items : items ? [items] : [];
    } catch (error) {
        errorMessage.value = '여행지 목록을 불러오지 못했습니다.'
        console.error(error)
    }
};
</script>

<style scoped>

        section {
            padding: 55px 0;
        }

        .section-title {
            margin-bottom: 25px;
        }
        .section-title h2 {
            font-size: 25px;
            margin-bottom: 8px;
        }

        .section-title p {
            color: #64748b;
        }

        .search-box {
            display: flex;
            flex-wrap: wrap;
            gap: 12px;
            padding: 22px;
            background: white;
            border: 1px solid #e5e9ef;
            border-radius: 12px;
        }

        .search-box select {
            flex: 1;
            min-width: 180px;
            padding: 12px;
            border: 1px solid #dce2eb;
            border-radius: 7px;
            background: white;
        }

        .search-box button {
            min-width: 120px;
        }

        .result-info {
            margin: 25px 0 15px;
            color: #64748b;
        }

        .result-list {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(240px, 1fr));
            gap: 20px;
        }


</style>