import { createRouter, createWebHistory } from 'vue-router'
import HomeView from './views/HomeView.vue'
import CommunityListView from './views/CommunityListView.vue'
import PostDetailView from './views/PostDetailView.vue'
import PostFormView from './views/PostFormView.vue'
import AccountView from './views/AccountView.vue'
import MarathonDetailView from './views/MarathonDetailView.vue'
import MarathonReviewsView from './views/MarathonReviewsView.vue'
import AIChatView from './views/AIChatView.vue'
import {refreshSession, authState} from './services/api'

const router = createRouter({
  history: createWebHistory(),
  scrollBehavior() {
    return { top: 0 }
  },
  routes: [
    { path: '/', component: HomeView },
    { path: '/home', redirect: '/' },
    { path: '/account', component: AccountView },
    { path: '/community', component: CommunityListView },
    { path: '/community/write', component: PostFormView, meta: { requiresAuth: true } },
    { path: '/community/posts/:postId', component: PostDetailView },
    { path: '/community/posts/:postId/edit', component: PostFormView, meta: { requiresAuth: true } },
    { path: '/marathons/:id', name: 'marathon-detail', component: MarathonDetailView, meta: { standaloneLayout: true } },
    { path: '/marathons/:id/reviews', name: 'marathon-reviews', component: MarathonReviewsView, meta: { standaloneLayout: true } },
    { path: '/ai-chat', name: 'ai-chat', component: AIChatView, meta: { standaloneLayout: true } },
  ],
})

router.beforeEach(async (to) => {
  if (!to.meta.requiresAuth) return true
  if (!authState.loaded) await refreshSession()
  if (!authState.member) return { path: '/account', query: { redirect: to.fullPath } }
  return true
})

export default router
