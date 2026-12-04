<template>
    <div class="travel-card">
        <img :src="tour.firstimage || ''" :alt="tour.title"/>
        <div class="travel-card-content">
            <h3>{{tour.title}}</h3>
            <p>{{ tour.addr1 }}</p>
        </div>
    </div>
</template>

<script setup>
defineProps({
    tour: {
        type: Object,
        required: true,
    },
});
</script>

<style scoped>
    .travel-card {
        background: white;
        border: 1px solid #e5e9ef;
        border-radius: 12px;
        overflow: hidden;
    }

    .travel-card img {
        width: 100%;
        height: 170px;
        object-fit: cover;
        background: #e2e8f0;
    }

    .travel-card-content {
        padding: 17px;
    }

    .travel-card h3 {
        margin: 0 0 10px;
        font-size: 17px;
    }

    .travel-card p {
        margin: 0;
        color: #64748b;
        font-size: 13px;
        line-height: 1.6;
    }
</style>