import { ref } from 'vue'
import { createRouter, createWebHistory } from 'vue-router'
import HomeView from './views/HomeView.vue'
import CommunityListView from './views/CommunityListView.vue'
import PostDetailView from './views/PostDetailView.vue'
import PostFormView from './views/PostFormView.vue'
import AccountView from './views/AccountView.vue'
import MarathonDetailView from './views/MarathonDetailView.vue'
import MarathonReviewsView from './views/MarathonReviewsView.vue'
import AIChatView from './views/AIChatView.vue'
import { refreshSession, authState } from './services/api'

const router = createRouter({
  history: createWebHistory(),
  scrollBehavior() {
    return { top: 0 }
  },
  routes: [
    { path: '/passport/:tab(calendar|manage|preferences)?', component: () => import('./views/PassportView.vue'), meta: { page: 'passport', requiresAuth: true } },
    { path: '/picks', name: 'picks', component: () => import('./views/PicksView.vue'), meta: { page: 'picks' } },
    { path: '/', name: 'home', component: HomeView, meta: { page: 'home' } },
    { path: '/home', redirect: '/' },
    { path: '/account', name: 'account', component: AccountView, meta: { page: 'account' } },
    { path: '/signup', name: 'signup', component: AccountView, meta: { page: 'signup' } },
    { path: '/community', name: 'community', component: CommunityListView, meta: { page: 'community' } },
    { path: '/community/free', name: 'community-free', component: CommunityListView, meta: { page: 'community' } },
    { path: '/community/write', name: 'community-write', component: PostFormView, meta: { page: 'write', requiresAuth: true } },
    { path: '/community/free/write', name: 'community-free-write', component: PostFormView, meta: { page: 'write', requiresAuth: true } },
    { path: '/community/posts/:postId', name: 'community-post', component: PostDetailView, meta: { page: 'post' } },
    { path: '/community/posts/:postId/edit', name: 'community-edit', component: PostFormView, meta: { page: 'edit', requiresAuth: true } },
    { path: '/marathons/:id', name: 'marathon-detail', component: MarathonDetailView, meta: { page: 'race' } },
    { path: '/marathons/:id/reviews', name: 'marathon-reviews', component: MarathonReviewsView, meta: { page: 'reviews' } },
    { path: '/runners/:memberId', redirect: to => ({ name: 'runner-stamps', params: to.params }) },
    { path: '/passport/runners/:memberId', name: 'runner-stamps', component: () => import('./views/PassportView.vue'), meta: { page: 'passport' } },
    { path: '/ai-chat', name: 'ai-chat', component: AIChatView, meta: { page: 'ai' } },
  ],
})

export const passportLoginTarget = ref('')

router.beforeEach(async (to, from) => {
  if (to.name === 'runner-stamps') {
    if (!authState.loaded) await refreshSession()
    if (authState.member && String(authState.member.id) === to.params.memberId) return '/passport'
  }
  if (['account', 'signup'].includes(to.name)) {
    if (!authState.loaded) await refreshSession()
    if (authState.member) return '/passport/preferences'
  }
  if (!to.meta.requiresAuth) return true
  if (!authState.loaded) await refreshSession()
  if (!authState.member && to.meta.page === 'passport') {
    passportLoginTarget.value = to.fullPath
    return from.matched.length ? false : { path: '/', replace: true }
  }
  if (!authState.member) return { path: '/account', query: { redirect: to.fullPath } }
  return true
})

export default router
