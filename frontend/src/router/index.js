import { createRouter, createWebHistory } from 'vue-router'
import HomeView from '../views/HomeView.vue'
import SearchView from '@/views/SearchView.vue'
import AIChatView from '@/views/AIChatView.vue'


const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    {
      path: '/',
      name: 'home',
      component: HomeView,
      redirect: {name: 'search'},
      children: [
        {
          path: 'search',
          name: 'search',
          component: SearchView
        },
        {
          path: 'qna',
          name: 'qna',
          component: () => import('@/views/QnaView.vue'),
        },
      ]
    },
    {
      path: '/ai-chat',
      name: 'ai-chat',
      component: AIChatView
    }
  ],
})

export default router
